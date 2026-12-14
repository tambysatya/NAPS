{flakeRoot, lib, inputs, config, ...}:

let
    utils = import ../lib {inherit inputs lib flakeRoot;};    
    types = import "${flakeRoot}/lib/types" {inherit lib inputs;};
    
    backends = types.submodule {
        options = {
            args = lib.mkOption { #The retention policy of this backend (only for updates, long-term, the region in case of S3 backend, ...)
                description = "Type of arguments passed to each function exposed";
                type = types.nullOr types.raw;
                default = null;
            };
            acceptedInput = lib.mkOption {
                description = ''
                    The type of input sources for the write method, e.g.:
                        stdio: reads a stream directly
                        disks: reads a device (e.g. for snapshots)
                        directory: reads a filesystem directory
                '';
                type = types.str;
            };
            acceptedOutput = lib.mkOption {
                description = ''
                    The type of output targets for the read method, e.g.:
                        stdio: reads a stream directly
                        disks: reads a device (e.g. for snapshots)
                        directory: reads a filesystem directory
                '';
                type = types.str;
            };
            links = lib.mkOption {
                description = "Requested links. Args -> backup_ref -> Map Type [Access]";
                type = types.functionTo (types.functionTo (types.attrsOf (types.listOf types.access)));
            };
            write = lib.mkOption {
                description = ''
                   Writes the input
                   type: Args -> backup_ref -> Command
                '';
                type = types.functionTo (types.functionTo types.str);
            };
            read = lib.mkOption {
                description = ''
                   Function providing a script that pushes a stream in stdio containing the specified backup
                   type: Args -> backup_ref -> Command
                '';
                type = types.functionTo (types.functionTo types.str);
            };
            clean = lib.mkOption {
                description = ''
                   Function providing a script that cleans everything related to backup_ref
                   type: Args -> backup_ref -> Command
                '';
                type = types.functionTo (types.functionTo types.str);
            };
        };
    };
    orchestratorCommand = 
        with types;
        functionTo (functionTo (functionTo (functionTo str)));
    orchestrator = types.submodule {
        options = {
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
                type = types.str;
            };

            mkSave = lib.mkOption {
                description = ''
                   type: orchestrator_args -> backend_args -> backend -> backup_ref -> Command
                   where Command is a bash script saving everything related to backup_ref
                '';
                type = orchestratorCommand;
            };
            mkRestore = lib.mkOption {
                description = ''
                   type: orchestrator_args -> backend_args -> backend -> backup_ref -> Command
                   where Command is a bash script restoring everything related to backup_ref
                '';
                type = orchestratorCommand;
            };
            mkClean = lib.mkOption {
                description = ''
                   type: orchestrator_args -> backend_args -> backend -> backup_ref -> Command
                   where Command is a bash script removing everything related to backup_ref in the backend
                '';
                type = orchestratorCommand;
            };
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

}
