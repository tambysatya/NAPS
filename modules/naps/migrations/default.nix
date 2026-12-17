{flakeRoot, lib, inputs, config, path, pkgs,...}:

let
    utils = import "${flakeRoot}/lib" {inherit lib inputs;};

    processRule = 
        instanceUID: ruleName: {orchestrator, bakend}:
        let
            orchestrator = config.naps.lib.migrations.orchestrators.${orchestrator.name};
            orchestratorArgs = orchestrator.config;
            backend = config.naps.lib.migrations.backends.${backend.name};
            backendArgs = backend.config;
        in {
            ${ruleName} = {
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
        };

in {
    imports = [
        ./options.nix
    ];
}
