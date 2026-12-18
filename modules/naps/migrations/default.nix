{flakeRoot, lib, inputs, config, path, pkgs,...}:

let
    utils = import "${flakeRoot}/lib" {inherit lib inputs;};

    processRule = 
        instanceUID: orchestratorDescription: ruleName: rule: 
        let
            orchestrator = config.naps.lib.migrations.orchestrators.${orchestratorDescription.name};
            orchestratorArgs = orchestratorDescription.config;
            backend = config.naps.lib.migrations.backends.${rule.backend};
            backendArgs = rule.config;
        in {
            export = 
                let
                    callback = 
                        ref: cmd: #TODO problem
                        ''
                            ${cmd} | ${backend.write backendArgs instanceUID ruleName} "$today"/${ref}
                        '';
                in pkgs.writeShellScriptBin "migration-${instanceUID}-${ruleName}-export" ''
                    today=$(date +%Y%m%d)
                    ${orchestrator.mkExport orchestratorArgs instanceUID callback};
                '';
            import = 
                let
                    callback = 
                        ref: cmd:
                        ''
                            
                            ${backend.read backendArgs instanceUID ruleName} "$FILENAME"/${ref} | ${cmd}
                        '';
                in pkgs.writeShellScriptBin "migration-${instanceUID}-${ruleName}-import" ''
                        FILENAME="$1"
                        ${orchestrator.mkExport orchestratorArgs instanceUID callback};
                   '';
            list = 
                pkgs.writeShellScriptBin "migration-${instanceUID}-${ruleName}-list"
                  ''
                    ${backend.ls backendArgs instanceUID ruleName}
                  '';
            applyRetentionPolicy =  #TODO
                pkgs.writeShellScriptBin "migration-${instanceUID}-${ruleName}-applyRetentionPolicy" 
                ''
                    echo "NO RETENTION POLICY"
                '';
        };
        
        processInputs = 
            instanceUID: {orchestrator, rules}: lib.mapAttrs (processRule instanceUID orchestrator) rules;

        addLinks = 
            instanceUID: {orchestrator, rules}:
            let
                generateRuleLinks = 
                    ruleName: rule:
                    let
                        backend = config.naps.lib.migrations.backends.${rule.backend};
                        links = backend.links rule.config instanceUID ruleName;
                        processLink = 
                            linkType: links:
                            let mkUID = config.naps.lib.links.${linkType}.accessuid;
                            in lib.mkMerge (map (access: {${mkUID access} = access; })  links);
                    in lib.mapAttrs processLink links;
            in {
                consumes = lib.mkMerge (lib.mapAttrsToList generateRuleLinks rules);
            };

in {
    imports = [
        ./options.nix
    ];
    naps.inputs.links = lib.mapAttrs addLinks config.naps.inputs.migrations;
    naps.migrations.perInstance = lib.mapAttrs processInputs config.naps.inputs.migrations;
}
