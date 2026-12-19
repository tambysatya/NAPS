{flakeRoot, lib, inputs, config, pkgs, ...}:

/* Backup/Migration related commands */

let
    utils = import ../lib {inherit flakeRoot inputs lib config pkgs;};

    processScript =
        {instanceUID, script, description, args ? ""}:
        let 
            ins = config.naps.envs.instances.${instanceUID};
            remoteCmd = 
                utils.mkSSHCommand
                    "remote-backup-process"
                    {
                      env = utils.insEnv ins;   
                      port = 22;
                      script = '' 
                        ${lib.optionalString (args != "") "set -- ${args}"}
                        ${builtins.readFile (lib.getExe script)}
                      '';
                    };
        in ''
            set -euo pipefail
            echo -e "${utils.yellow description}"
            ${remoteCmd}
        '';
    processRule = 
        instanceUID: ruleName: rule:
        with utils; {
            export = processScript {inherit instanceUID; script = rule.export; description = "Launch export of ${bold instanceUID} into backend ${bold ruleName}";};
            import = processScript {inherit instanceUID; script = rule.import; description = "Launch import of ${bold instanceUID} from backend ${bold ruleName}: ${bold "$1"}"; args = "$1";};
            list = processScript {inherit instanceUID; script = rule.list; description = "Listing backups of ${bold instanceUID} in backend ${bold ruleName}";};
            applyRetentionPolicy = processScript {inherit instanceUID; script = rule.applyRetentionPolicy; description =  "Applying retention policy on ${bold instanceUID} in backend ${bold ruleName}";};
        };
    processRules = instanceUID: lib.mapAttrs (processRule instanceUID);
in 
{
    naps.commands.subcommands.instances.backup = lib.mapAttrs processRules config.naps.migrations.perInstance;
}

