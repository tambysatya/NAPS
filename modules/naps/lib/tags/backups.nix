{flakeRoot, lib, inputs, pkgs, path, config, ...}:
let

    documentation = ''
        A set of backup-rules which are a tuple containing
            - the trigger policy: in which situation and how the backup is triggered
            - the backend: where the data are stored
        Type: Map BackupRuleName BackupRule
    '';

    utils = import ./utils {inherit flakeRoot lib inputs path pkgs;};
    types = import "${flakeRoot}/lib/types" {inherit lib inputs;};

    backend = types.submodule {
        options = {
            name = lib.mkOption {
                description = "The name of the selected backend. See naps.lib.migrations.backends for more informations";
                type = types.str;
            };
            config = lib.mkOption {
                description = "The specific configuration of the selected backend. See naps.lib.migrations.backends.<name> for more informations";
                type = types.anything;
            };
        };
    };
    backupRule = types.submodule {
        options = {
            when = lib.mkOption {
                description = ''
                    The triggering policy: when this rule should be triggered
                '';
                type = types.enum ["snapshot-on-update" "longterm-backup"];
            };
            backend = lib.mkOption {
                description = ''
                    The selected backend on which the datas will be stored. 
                '';
                type = backend;
            };
        };
    };

in {

    naps.lib.tags.backups = {
        inherit documentation;
        type = types.attrsOf backupRule;
    };
}

