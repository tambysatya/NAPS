{flakeRoot, lib, inputs, config, pkgs, ...}:

/* Backup/Migration related commands */

let
    utils = import ../lib {inherit flakeRoot inputs lib config pkgs;};

    processScript =
        {instanceUID, script, description}:
        let 
            ins = config.naps.envs.instances.${instanceUID};
            remoteCmd = 
                utils.mkSSHCommand
                    "remote-backup-process"
                    {
                      env = utils.insEnv ins;   
                      port = 22;
                      script = script;
                    };
        in ''
            set -euo pipefail
            echo -e "${utils.yellow description}"
            ${remoteCmd} "$@"
        '';
    processRule = 
        ruleName: 
        isLocal:  #in case of link processing, do not shutdown the dependencies
        instanceUID: rule:
        with utils; {
            export = processScript {
                        inherit instanceUID;
                        script = lib.getExe rule.export; description = "Launch export of ${bold instanceUID} into backend ${bold ruleName}";
                };
            import = processScript {
                        inherit instanceUID;
                        script = lib.getExe rule.import; description = "Launch import of ${bold instanceUID} from backend ${bold ruleName}: ${bold "$1"}";
                };
            list = processScript {
                        inherit instanceUID;
                        script = lib.getExe rule.list; description = "Listing backups of ${bold instanceUID} in backend ${bold ruleName}";
                };
            applyRetentionPolicy = processScript {
                        inherit instanceUID;
                        script = lib.getExe rule.applyRetentionPolicy; description =  "Applying retention policy on ${bold instanceUID} in backend ${bold ruleName}";
               };
        };
    processRules = 
        instanceUID: rules:
        let 
            process = 
                ruleName: rule@{links, local}:
                let 
                        localScripts = processRule ruleName true instanceUID local;
                        linksScripts = lib.mapAttrs (processRule ruleName false)  links;

                        mkScript = command-name: ''
                            ${lib.concatStringsSep "\n" (lib.mapAttrsToList (uid: scripts: scripts.${command-name}) linksScripts)}
                            ${localScripts.${command-name}}
                        '';
                        export = pkgs.writeShellScript "${instanceUID}-export" ''
                            ${config.naps.commands.subcommands.instances.shutdown.${instanceUID}}
                            ${mkScript "export"}
                            ${config.naps.commands.subcommands.instances.restart.${instanceUID}}
                        '';
                        import = pkgs.writeShellScript "${instanceUID}-import" ''
                            ${config.naps.commands.subcommands.instances.shutdown.${instanceUID}}
                            ${mkScript "import"}
                            ${config.naps.commands.subcommands.instances.restart.${instanceUID}}
                        '';
                        list = pkgs.writeShellScript "${instanceUID}-list" (mkScript "list");
                        applyRetentionPolicy = pkgs.writeShellScript "{instanceUID}-applyRetention" (mkScript "applyRetentionPolicy");
                in {inherit export import list applyRetentionPolicy;};

        in lib.mapAttrs process rules;
in 
{
    naps.commands.subcommands.instances.backup = lib.mapAttrs processRules config.naps.migrations.perInstance;
}

