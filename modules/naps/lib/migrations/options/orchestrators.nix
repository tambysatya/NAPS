{flakeRoot, lib, inputs, config, pkgs, ...}:

    /* Orchestrators provide a iterator-like that call a function on each logical 
       data, passing as an arguments both of the data identifier and a script to 
       extract/restore these data from the service.
       This callback is supposed to be generated according the selected policy and
       backend
       Type: OrchestratorArgs -> ServiceUID -> (data_ref -> save/restore script -> script) -> script
    */

let
    types = import "${flakeRoot}/lib/types" {inherit lib inputs;};
    orchestratorCommand = 
        with types; 
        functionTo (functionTo (functionTo path));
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

            prepare = lib.mkOption {
                description = ''
                    type: OrchestratorArgs -> ServiceUID -> script
                    What to do before any backup (e.g. shutdown the service, enable maintenance mode,...)
                '';
                type = with types; functionTo (functionTo path);
                default = args: instanceUID: pkgs.writeShellScriptBin "default-prepare.sh" "";
            };
            finalize = lib.mkOption {
                description = ''
                    type: OrchestratorArgs -> ServiceUID -> script
                    What to do after any backup (e.g. restart the service, disable maintenance mode,...)
                '';
                type = with types; functionTo (functionTo path);
                default = args: instanceUID: pkgs.writeShellScriptBin "default-finalize.sh" "";
            };
        };
    };
in 

{
    options.naps.lib.migrations.orchestrators = lib.mkOption {
        description = "Backups orchestrators: procedure that generates and restores the datas stored within a backend.";
        type = types.attrsOf orchestrator;
        default = {};
    };
}
