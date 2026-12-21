{lib, inputs, ...}:

let

    types = lib.types;

    migrationScripts = types.submodule {
        options = {
            export = lib.mkOption {
                description = "Exports the data to the backend";
                type = types.path;
            };
            import = lib.mkOption {
                description = ''
                    Imports data from a backend
                    This command takes the name of the backup as an argument
                '';
                type = types.path; 
            };
            list = lib.mkOption {
                description = "Lists all the backups of this rule";
                type = types.path;
            };
            applyRetentionPolicy = lib.mkOption {
                description = "Purges the backend according to the retention rule";
                type = types.path;
            };
        };
    };
    ruleScripts = types.submodule {
        options = {
            local = lib.mkOption {
                description = "Script that should be run on the considered instance";
                type = migrationScripts;
            };
            links = lib.mkOption {
                description = "Script that should be run on the instances storing data through a link";
                type = types.attrsOf migrationScripts;
                default = {};
            };
        };
    };

in {
    options.naps.migrations.perInstance = lib.mkOption {
        description = ''
            Migrations scripts for each instance. Note since each
            Type: Map InstanceUID (Map RuleName RuleScripts)

        '';
        type = types.attrsOf (types.attrsOf ruleScripts);
        default = {};
    };
    options.naps.migrations.perVM = lib.mkOption {
        description = ''
            Migrations scripts for each virtual machine
            Type: Map InstanceUID (Map RuleName RuleScripts)

        '';
        type = types.attrsOf (types.attrsOf ruleScripts);
        default = {};
    };
}
