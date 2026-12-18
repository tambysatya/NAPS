{flakeRoot, lib, inputs, config, pkgs, ...}:

/* Backup/Migration related commands */

let
    utils = import ./lib {inherit flakeRoot inputs lib config pkgs;};

    processScript =
        instanceUID: script: description:
        let 
            ins = config.naps.envs.instances.${instanceUID};
        in ''
            set -euo pipefail
            echo -e "${utils.yellow description}"
            ${utils.mkSSHCommand
                "remote-backup-process"
                {
                  env = utils.insEnv ins;   
                  port = 22;
                  inherit script;
                }}
        '';
    processRule = 
        instanceUID: ruleName: rule:
        with utils; {
            export = processScript instanceUID rule.export "Launch export of ${bold instanceUID} into backend ${bold ruleName}";
            import = processScript instanceUID rule.import "Launch import of ${bold instanceUID} from backend ${bold ruleName}";
            list = processScript instanceUID rule.import "Listing backups of ${bold instanceUID} in backend ${bold ruleName}";
            applyRetentionPolicy = processScript instanceUID rule.applyRetentionPolicy "Applying retention policy on ${bold instanceUID} in backend ${bold ruleName}";
        };
    processRules = instanceUID: lib.mapAttrs (processRule instanceUID);
in 
{
    naps.commands.subcommands.instances.backup = lib.mapAttrs processRules config.naps.migrations.perInstance;
}

