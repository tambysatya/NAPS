{flakeRoot, lib, inputs, pkgs, path, config, ...}:
let

    documentation = ''
        A set of backup-rules describing which backend
        to use for occasional snapshots (allowing to
        rollback data) and periodic backups.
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
    backups = types.submodule {
        options = {
            on-update = lib.mkOption {
                description = ''
                    Which backend to use before any update
                '';
                type = types.nullOr backend;
                default = null;
            };
            periodic = lib.mkOption {
                description = ''
                    Which backend to use for periodic backups
                '';
                type = types.nullOr backend;
                default = null;
            };
        };
    };

in {

    naps.lib.tags.backups = {
        inherit documentation;
        type = backups;
    };
}

