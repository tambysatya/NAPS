{flakeRoot, lib, inputs, config, path, pkgs,...}:

let
    utils = import "${flakeRoot}/lib" {inherit lib inputs;};

    processOrchestrator = 
        instanceUID: ruleName: dir: rule: orchestratorDescription: 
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
                            ${cmd} | ${lib.getExe (backend.write backendArgs instanceUID ruleName)} "$TODAY"/${dir}/${ref}
                        '';
                in pkgs.writeShellScriptBin "migration-${instanceUID}-${ruleName}-export" ''
                    export TODAY=$(${pkgs.coreutils}/bin/date +%Y%m%d-%H%M%S)
                    ${lib.getExe (orchestrator.mkExport orchestratorArgs instanceUID callback)}
                '';
            import = 
                let
                    callback = 
                        ref: cmd:
                        ''
                            set -x
                            ${lib.getExe (backend.read backendArgs instanceUID ruleName)} "$FILENAME"/${dir}/${ref} | ${cmd}
                        '';
                in pkgs.writeShellScriptBin "migration-${instanceUID}-${ruleName}-import" ''
                        export FILENAME="$1"
                        echo "FILENAME=$FILENAME"
                        ${lib.getExe (orchestrator.mkImport orchestratorArgs instanceUID callback)}
                   '';
            list = 
                pkgs.writeShellScriptBin "migration-${instanceUID}-${ruleName}-list"
                  ''
                    ${lib.getExe (backend.ls backendArgs instanceUID ruleName)}
                  '';
            applyRetentionPolicy =  #TODO
                pkgs.writeShellScriptBin "migration-${instanceUID}-${ruleName}-applyRetentionPolicy" 
                ''
                    echo "NO RETENTION POLICY"
                '';
        };
        
        processRule = 
            instanceUID: orchestrator: links: ruleName: rule: {
                local = processOrchestrator instanceUID ruleName "local" rule orchestrator ;
                links = lib.mapAttrs (linkname: processOrchestrator instanceUID ruleName "links/${linkname}" rule) links;
            };
        processInputs = 
            instanceUID: {orchestrator, links, rules}: lib.mapAttrs (processRule instanceUID orchestrator links) rules;

        addBackendsLinks = 
            instanceUID: {orchestrator, rules, ...}:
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

    addPackages = 
        instanceUID: rules:
        let
            addRulePackages = 
                 ruleName: insuid: rule@{import, export,...}:
                let
                    envuid = utils.insEnvUID (config.naps.envs.instances.${insuid});
                in {
                    ${envuid} = [rule.import rule.export rule.applyRetentionPolicy rule.list];
                };
            addAllRulesScripts =
                ruleName: rule@{links, local}:
                lib.mkMerge [
                    (addRulePackages ruleName instanceUID local)
                    (lib.mkMerge 
                        (lib.mapAttrsToList 
                            (addRulePackages ruleName)
                            links))
                ];
                

        in lib.mkMerge (lib.mapAttrsToList addAllRulesScripts rules);

in {
    imports = [
        ./options.nix
    ];
    naps.inputs.links = lib.mapAttrs addBackendsLinks config.naps.inputs.migrations;
    naps.migrations.perInstance = lib.mapAttrs processInputs config.naps.inputs.migrations;

    naps.inputs.packages = lib.mkMerge (lib.mapAttrsToList addPackages config.naps.migrations.perInstance);
}
