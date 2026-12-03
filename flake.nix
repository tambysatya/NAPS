{
	description = "Automatic generation of Terraform and NixOS configurations for a small research lab";
	inputs = {
		nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
		disko = {
			url = "github:nix-community/disko";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		provisioner = {
			url = "github:tambysatya/secrets-provisioner";
			inputs.nixpkgs.follows = "nixpkgs";
		};
        terranix = {
          url = "github:terranix/terranix";
                inputs.nixpkgs.follows = "nixpkgs";
        };
	};

  outputs = inputs@{nixpkgs, self, terranix, provisioner, ...}:

let
    system = "x86_64-linux";
    lib = nixpkgs.lib;
    utils = import ./lib {inherit lib inputs;};
    pkgs = nixpkgs.legacyPackages.${system};

    flakeRoot = ./.;

    terranix-generator_fun = args:
        let conf = compileModule args;
        in (import ./lib/terranix {inherit lib inputs; inherit (conf) naps registry; }).generator;

    services = [
        ./services/forgejo/register.nix
        ./services/garage/register.nix
        ./services/hydra/register.nix
        ./services/journald-remote/register.nix
        ./services/keycloak/register.nix
        ./services/nextcloud/register.nix
        ./services/openldap/register.nix
        ./services/postgres/register.nix
        ./services/step-ca/register.nix

        ./services/step-renew/register.nix
    ];
    compileModule = # A SINGLE FUNCTION TO RULE THEM ALL
        {
         extraArgs ? {
            path = "${inputs.self.outPath}/.secrets";
         },
         modules, # extra modules that are imported (typically: services). Must includes two files: register.nix and default.nix
         ...
        }:
           (lib.evalModules {
               specialArgs = {inherit inputs lib pkgs flakeRoot;} // extraArgs;
               modules = [
                  "${nixpkgs}/nixos/modules/misc/assertions.nix"
                  ./modules/naps

                ] ++ modules ++ services;
           });
    compileConfig = args: (compileModule args).config;
    compileNAPS = args: (compileConfig args).naps;

    nixos-generator = args@{extraArgs,
                            view ? (config: {}), # config -> attrSet : an attrSet extracted from the phase 1 and passed to the phase2 
                            ...}: 
        let conf = compileConfig args; 
            naps = conf.naps;
            vmconfs = lib.filterAttrs 
                            (name: _: naps.envs.all.${name}.type == "vm")
                            naps.outputs.systems;
            configs = lib.mapAttrs
                            (vmname: vmconf:
                                lib.nixosSystem {
                                    inherit system; 
                                    specialArgs = {
                                        inherit inputs flakeRoot;
                                        envuid = vmname;
                                        naps = naps // {outputs = {systems = {}; domains = {};}; };
                                        extraArgs = extraArgs // view conf; # passing extraArgs as well (to transmit to the containers)
                                    } // extraArgs // view conf;
                                    modules = [
                                        inputs.disko.nixosModules.disko    

                                        ./modules/step-renew # the module of the custom package step-renew
                                        vmconf
                                    ];
                                })
                            vmconfs;
        in configs;


        compileGenAssets= 
            args:
                let naps = compileNAPS args;
                    pkg = pkgs.writeShellApplication {
                                name = "gen-assets"; 
                                runtimeInputs = [
                                    pkgs.openssl
                                    pkgs.openldap
                                    pkgs.step-cli
                                    pkgs.gzip
                                ];
                                text = naps.assets.outputs.scripts.generate;
                           };
                in {
                    packages.${system}."gen-assets"= pkg;
                    apps.${system}.gen-assets= {
                        type = "app";
                        program = lib.getExe pkg;
                        meta.description = "Generates all the assets";
                    };
                };

        compileInstallAssets = 
            args:
            let naps = compileNAPS args;


                build =
                    name: script: 
                    let pkg = pkgs.writeShellApplication {
                                    name = "install-assets-${name}";
                                    text = script;
                               };
                    in {
                        packages.${system}."install-assets-${name}"= pkg;
                        apps.${system}."install-assets-${name}" = {
                            type = "app";
                            program = lib.getExe pkg;
                            meta.description = "Install assets for ${name}";
                        };
                    };
            in utils.mergeAll (lib.mapAttrsToList build naps.assets.outputs.scripts.install);


        compileBuildDomains = 
            args:
            let naps= compileNAPS args;
                pkg = ((import tools/build-domains) ({inherit flakeRoot inputs lib pkgs naps;} // args.extraArgs)).buildDomains;
            in {
                packages.${system}.build-domains = pkg; 
                apps.${system}.build-domains = {
                    type = "app";
                    program = lib.getExe pkg;
                    meta.description = "Generate terranix configurations";
                };
            };
               
               


        compileVisualization = 
            args:
                let conf = compileConfig args;
                    script =(import tools/visualization/main.nix 
                                {inherit inputs lib pkgs;
                                 inherit (conf) naps registry;}).main;
                in {
                    packages.${system}.visualization = script;
                    apps.${system}.visualization = {
                        meta.description = "Visualize your napsstructure using graphviz";
                        type = "app";
                        program = lib.getExe script;
                    };
                };
 
                            

        compileProvisioner = args:
            let naps= compileNAPS args;
                pkg = provisioner.packages.${system};

                host = naps.topology.provisioner.hostname;
                ports = naps.topology.provisioner.ports;
                provisionerExe = lib.getExe provisioner.packages.${system}.default;

                provisionerTokens = pkgs.writeShellApplication {
                    name = "provisioner-token";
                    text = ''
                        set -x
                        PROVISIONER_DIR=$1
                        export TOKEN_DIR="$PROVISIONER_DIR/secrets"
                        ${provisionerExe} \
                            --port ${lib.toString ports.tokens} \
                            --ssl_cert "$PROVISIONER_DIR/ssl/crt" \
                            --ssl_key "$PROVISIONER_DIR/ssl/key"
                    '';
                };
                provisionerMTLS = pkgs.writeShellApplication {
                    name = "provisioner-mtls";
                    text = ''
                        set -x
                        PROVISIONER_DIR=$1
                        export TOKEN_DIR="$PROVISIONER_DIR/mtls/"
                        ${provisionerExe} \
                            --port ${lib.toString ports.mtls} \
                            --ssl_cert "$PROVISIONER_DIR/ssl/crt" \
                            --ssl_key "$PROVISIONER_DIR/ssl/key" \
                            --ssl_ca "$PROVISIONER_DIR/ssl/root_ca.crt"
                    '';
                };
                mkService = name: package: ''
                    cat > $out/${name}.service <<EOF
                    [Unit]
                    Description=NAPS: provisioning service

                    [Service]
                    ExecStart=${lib.getExe package} %h/.local/naps/provisioner
                    Restart=on-failure
                    EOF
                '';
            in {
                packages.${system} = {
                    provisioner-tokens = provisionerTokens;
                    provisioner-mtls = provisionerMTLS;
                    provisioner-services = pkgs.runCommand "provisioner-services" {} ''
                        mkdir -p $out
                        ${mkService "provisioner-tokens" provisionerTokens}
                        ${mkService "provisioner-mtls" provisionerMTLS}
                    '';
                };
                apps.${system} = {
                    provisioner-tokens = {
                        type = "app";
                        meta.description = "Token-based provisioner";
                        program = lib.getExe provisionerTokens;
                    };
                    provisioner-mtls = {
                        type = "app";
                        meta.description = "mTLS-based provisioner";
                        program = lib.getExe provisionerMTLS;
                    };
                };
            };

        compileNapsApp = args:
            let napsscript = import ./tools/naps ({inherit flakeRoot inputs lib pkgs; } // args.extraArgs);
            in {
                packages.${system}.naps = napsscript; 
                devShells.${system}.default = pkgs.mkShell {
                    packages = [napsscript];
                };
            };



    


        
        compileTerranix = 
            args:
                let conf = compileConfig args;
                in terranix.lib.terranixConfiguration {
                            inherit system;
                            modules = [
                               conf.naps.outputs.domains
                            ];
                            extraArgs = {inherit inputs lib;};
                        };
        compileNixos =
            args: utils.mergeAll [(nixos-generator args) 
                                  {iso = compileIso args;}];

         compileIso = args:
            let naps = compileNAPS args;
            in lib.nixosSystem {
                inherit system;
                specialArgs = {inherit inputs lib flakeRoot naps;} // args.extraArgs;
                modules = [
                        "${nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
                        ./modules/autoinstall
                        naps.outputs.iso
                ];
            };
         gen-config-checks =
            flake-inputs:
                    builtins.mapAttrs
                        (_: nixosConfig:
                            nixosConfig.config.system.build.toplevel)
                        flake-inputs.self.nixosConfigurations;
                


            

        
        #args = {file=./examples/example.nix; flake-path=inputs.self.outPath;};
        exampleArgs = {modules = [./examples/example.nix]; extraArgs = {path=flakeRoot;};};


        exposeApps = 
            args:
            utils.mergeAll [
                (compileNapsApp args)
                (compileGenAssets args) 
                (compileInstallAssets args)
                (compileBuildDomains args)
                (compileProvisioner args)
                #(compileVisualization args)
            ];

        # documentation
        module = compileModule exampleArgs;
        optionsJSON = (pkgs.nixosOptionsDoc {options = module.options;}).optionsJSON;

        # Returns the hash of each configuration (iso excluded)
        getVMStates = 
            lib.filterAttrs (name: _: name != "iso")
                (lib.mapAttrs 
                    (name: config:
                    let toplevel = config.config.system.build.toplevel;
                    in {
                        drv = lib.toString toplevel.drvPath;
                        out = lib.toString toplevel.outPath;
                    })
                    self.nixosConfigurations);

    in utils.mergeAll [
        (exposeApps exampleArgs) #TODO
        {
          

          lib = {
            inherit getVMStates;
            inherit compileModule compileNAPS compileTerranix exposeApps compileNixos compileIso;
            inherit gen-config-checks;
            inherit utils;
          };


          infra = compileNAPS exampleArgs;
          #infra = utils.sanitize (compileNAPS exampleArgs);
          terranix = compileTerranix exampleArgs;

          checks.${system} = gen-config-checks inputs;

          packages.${system}.options-doc = 
            pkgs.runCommand "naps-doc" {
                nativeBuildInputs = [pkgs.ndg];
            } ''
                mkdir -p out
                ndg -c ${./docs}/ndg.toml \
                   html \
                   --input-dir ${./docs} \
                    --output-dir $out \
                   --module-options ${optionsJSON}/share/doc/nixos/options.json 
                    #--title "NAPS documentation" \
            '';
                       

          nixosConfigurations = compileNixos exampleArgs;
          nixosModules = {
            naps.services = ./modules/naps/services;
          };
          hydraJobs = {
            inherit (self) checks terranix packages;
          };
          templates = {
            default = {
                path = ./templates;
                description = "Scheme of configurations.";
            };
          };

          /* Additional outputs for debugging */
          services = lib.mapAttrs (_: x: builtins.removeAttrs x ["configureListen"] ) (compileNAPS exampleArgs).services;
      }

      ];

}

