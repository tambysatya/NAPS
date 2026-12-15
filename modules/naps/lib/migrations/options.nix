{flakeRoot, lib, inputs, config, ...}:

let
    types = import "${flakeRoot}/lib/types" {inherit lib inputs;};
    
    backends = types.submodule {
        options = {
            documentation = lib.mkOption {
                description = "documentation of the backend";
                type = types.str;
                default = "";
            };
            args = lib.mkOption { #The retention policy of this backend (only for updates, long-term, the region in case of S3 backend, ...)
                description = "Type of arguments passed to each function exposed";
                type = types.nullOr types.raw;
                default = null;
            };
            acceptedSources = lib.mkOption {
                description = ''
                    The type of input sources for the write method, e.g.:
                        stdio: reads a stream directly
                        disks: reads a device (e.g. for snapshots)
                        directory: reads a filesystem directory
                '';
                type = types.listOf types.str;
            };
            links = lib.mkOption {
                description = "Requested links. Args -> ServiceUID -> Map Type [Access]";
                type = types.functionTo (types.functionTo (types.attrsOf (types.listOf types.access)));
            };
            write = lib.mkOption {
                description = ''
                   Writes the input
                   type: Args -> ServiceUID -> backup_ref -> Command
                '';
                type = types.functionTo (types.functionTo types.str);
            };
            read = lib.mkOption {
                description = ''
                   Function providing a script that pushes a stream in stdio containing the specified backup
                   type: Args -> ServiceUID -> backup_ref -> Command
                '';
                type = types.functionTo (types.functionTo types.str);
            };
            clean = lib.mkOption {
                description = ''
                   Function providing a script that cleans everything related to the backup_ref of the serviceUID
                   type: Args -> ServiceUID -> backup_ref -> Command
                '';
                type = types.functionTo (types.functionTo types.str);
            };
            alreadyExistsP = lib.mkOption {
                description = ''
                   Function providing a script that checks if the backup_ref of the serviceUID already exists
                   type: Args -> ServiceUID -> backup_ref -> Command
                '';
                type = types.functionTo (types.functionTo types.str);
            };

            mvOrFail = lib.mkOption { 
                description = '' 
                   Function providing a script that renames a backup_ref of the serviceUID. If the new backup_ref
                   exists, an error should be raised
                   type: Args -> ServiceUID -> backup_ref -> backup_ref -> Command

                '';
            };

        };
    };

    /* Orchestrators provide a iterator-like that call a function on each logical 
       data, passing as an arguments both of the data identifier and a script to 
       extract/restore these data from the service.
       This callback is supposed to be generated according the selected policy and
       backend
       Type: OrchestratorArgs -> ServiceUID -> (data_ref -> save/restore script -> script) -> script
    */
    orchestratorCommand = 
        with types; 
        functionTo (functionTo (functionTo str));
    orchestrator = types.submodule {
        options = {
            documentation = lib.mkOption {
                description = "Documentation of the orchestrator";
                type = types.str;
                default = "";
            };
            args = lib.mkOption { 
                description = "Type of orchestrator_args (passed to each exposed function)";
                type = types.nullOr types.raw;
                default = null;
            };
            acceptedOutput = lib.mkOption {
                description = ''
                    The type of output target generated/consumed by the orchestrator, e.g.:
                        stdio: reads a stream directly
                        disks: reads a device (e.g. for snapshots)
                        directory: reads a filesystem directory
                '';
                type = types.listOf types.str;
            };

            mkImport = lib.mkOption {
                description = ''
                   type: OrchestratorArgs -> ServiceUID -> (data_ref -> import_command -> script) -> script
                   where import_command is a bash script saving everything related to the data_ref
                '';
                type = orchestratorCommand;
            };
            mkExport = lib.mkOption {
                description = ''
                   type: OrchestratorArgs -> ServiceUID -> (data_ref -> export_command -> script) -> script
                   where export_command is a bash script restoring everything related to the data_ref
                '';
                type = orchestratorCommand;
            };
            mkClean = lib.mkOption {
                description = ''
                   type: OrchestratorArgs -> ServiceUID -> (data_ref -> script) -> script
                   Note that there is no "cleanç_command" passed as an argument since this operation
                   should concern the backend only
                '';
                type = orchestratorCommand;
            };
        };
    };

    # PolicyArgs -> BackendArgs -> Backend -> ServiceUID -> BackupRuleName -> (data_ref -> command -> script)
    policyCommand = with types; functionTo (functionTo (functionTo (functionTo (functionTo (functionTo (functionTo str))))));
    policy = types.submodule {
        documentation = lib.mkOption {
            description = "Documentation of the orchestrator";
            type = types.str;
            default = "";
        };
        args = lib.mkOption { 
            description = "Type of orchestrator_args (passed to each exposed function)";
            type = types.nullOr types.raw;
            default = null;
        };
        mkOnImport = lib.mkOption {
            description = ''
                Generates a callback used whenever the orchestrator wants to import datas.
                Type: PolicyArgs -> BackendArgs -> Backend -> ServiceUID -> BackupRuleName
                      -> (data_ref -> import_command -> script).
                Parenthesis are explicitely added to put emphasis on the curryfication.
            '';
            type = policyCommand;
        };
        mkOnExport = lib.mkOption {
            description = ''
                Generates a callback used whenever the orchestrator wants to export datas.
                Type: PolicyArgs -> BackendArgs -> Backend -> ServiceUID -> BackupRuleName
                      -> (data_ref -> export_command -> script).
                Parenthesis are explicitely added to put emphasis on the curryfication.
            '';
            type = policyCommand;
        };
        mkOnClean = lib.mkOption {
            description = ''
                Generates a callback used whenever the orchestrator wants to export datas.
                Type: PolicyArgs -> BackendArgs -> Backend -> ServiceUID -> BackupRuleName
                      -> (data_ref -> script).
                Parenthesis are explicitely added to put emphasis on the curryfication.
            '';
            type = policyCommand;
        };
        mkNixosModule = lib.mkOption {
            description = ''
                A policy can generate a NixosModule that is appended to the configuration
                of the DeployementEnvironment. This is especially useful for policies 
                involving reccurents backups, therefore necessitating the creation of
                some systemd services.
                Type: PolicyArgs -> BackupRuleName -> NixosModule
            '';
            type = with types; functionTo (functionTo deferredModule);
            default = _: {};
        };
    };

in {

options.naps.lib.migrations.backends = lib.mkOption {
    description = "Backups backends: procedure that store data.";
    type = types.attrsOf backends;
    default = {};
};

options.naps.lib.migrations.orchestrators = lib.mkOption {
    description = "Backups orchestrators: procedure that generates and restores the datas stored within a backend.";
    type = types.attrsOf orchestrator;
    default = {};
};

options.naps.lib.migrations.policies = lib.mkOption {
    description = "Backups policies: procedure handling data retention policies (e.g. rotation between backups)";
    type = types.attrsOf orchestrator;
    default = {};
};

}
