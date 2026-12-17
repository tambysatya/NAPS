{flakeRoot, lib, inputs, config, ...}:

let
    types = import "${flakeRoot}/lib/types" {inherit lib inputs;};
    
    description = ''
        A backend proposes a list of functions that write/read
        data from/to a given backup. The input (in case of write)
        or output (in case of reading) goes to stdio/stdout.
    '';
    backends = types.submodule {
        options = {
            documentation = lib.mkOption {
                description = "documentation of the backend";
                type = types.str;
                default = "";
            };
            args = lib.mkOption { 
                description = "Type of arguments passed to each function exposed";
                type = types.nullOr types.raw;
                default = null;
            };
            links = lib.mkOption {
                description = "Requested links. Args -> ServiceUID -> RuleName -> Map Type [Access]";
                type = with types; functionTo (functionTo (functionTo (attrsOf (listOf access))));
                default = args: instanceuid: [];
            };
            write = lib.mkOption {
                description = ''
                   Writes the input
                   type: Args -> ServiceUID -> RuleName -> backup_ref -> Command
                '';
                type = with types; functionTo (functionTo (functionTo (functionTo path)));
            };
            read = lib.mkOption {
                description = ''
                   Function providing a script that pushes a stream in stdio containing the specified backup
                   type: Args -> ServiceUID -> RuleName -> backup_ref -> Command
                '';
                type = with types; functionTo (functionTo (functionTo (functionTo path)));
            };
            ls = lib.mkOption {
                description = ''
                    Function providing a script that lists all the backups concerning the backup_ref
                    type: Args -> ServiceUID -> RuleName -> backup_ref -> Command
                '';
                type = with types; functionTo (functionTo (functionTo (functionTo path)));
            };
            applyRetentionPolicy= lib.mkOption {
                description = ''
                   Function providing a script that applies the retention policy, specified in the args of the backend.
                   Typically, this can be "everything" (after an update for instance) or only the n last data
                   type: Args -> ServiceUID -> RuleName -> backup_ref -> Command
                '';
                type = types.functionTo (types.functionTo (types.functionTo types.path));
            };
            checkNotExistsP = lib.mkOption {
                description = ''
                   Function providing a script that checks if the backup_ref of the serviceUID already exists
                   type: Args -> ServiceUID -> RuleName -> backup_ref -> Command
                   return: true if the backup does not exists
                '';
                type = types.functionTo (types.functionTo (types.functionTo types.path));
            };

        };
    };
in {
    options.naps.lib.migrations.backends = lib.mkOption {
        inherit description;
        type = types.attrsOf backends;
        default = {};
    };
}

