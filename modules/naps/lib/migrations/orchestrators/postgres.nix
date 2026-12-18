{flakeRoot, inputs, config, lib, pkgs,...}:
let
    types = import "${flakeRoot}/lib/types" {inherit inputs lib;};
    orchestrator_args = types.submodule {
        options = {
            databases = lib.mkOption {
                description = "databases name to be exported";
                type = types.listOf types.str; #TODO attrsOf instead of list ? To pass specific migration options for each database ?
                default = [];
                apply = lib.unique;
            };
        };
    };

    #standardisation of names
    globalObjectsNames = instanceUID: "${instanceUID}-global";

    mkScript = 
       scriptName:
       globalCommand:
       perdbCommand:
       orchestratorArgs@{databases,...}:
       instanceUID:
       callback: # data_ref -> restore_command -> script
       pkgs.writeShellScriptBin scriptName
       ''
         ${callback (globalObjectsNames instanceUID) globalCommand}
         ${lib.concatMapStringsSep "\n"
            (database:
             callback database (perdbCommand database))
            databases}
       '';
    mkExport = 
        mkScript     
            "postgres-backup-export"
            "${lib.getExe pkgs.sudo} -u postgres ${pkgs.postgresql}/bin/pg_dumpall -U postgres --globals-only"
            (database: "${lib.getExe pkgs.sudo} -u postgres ${pkgs.postgresql}/bin/pg_dump -U postgres -Fc ${database}");
    mkImport = 
        mkScript 
            "postgres-backup-import"
            "${lib.getExe pkgs.sudo} -u postgres ${pkgs.postgresql}/bin/psql -U postgres -d postgres"
            (database: "${lib.getExe pkgs.sudo} -u postgres ${pkgs.postgresql}/bin/pg_restore -U postgres -d ${database}");
    mkClean = 
       orchestratorArgs@{databases,...}:
       instanceUID:
       callback: # data_ref -> script
       pkgs.writeShellScriptBin "postgres-backup-clean"
       ''
         ${callback (globalObjectsNames instanceUID)}
         ${lib.concatMapStringsSep "\n"
            (database:
             callback database)
            databases}
       '';
 

in {
config.naps.lib.migrations.orchestrators.postgres = {
   documentation = "Orchestrator generating and restoring stdio flux using pg_dump and pg_restore. Outputs the global objects as well";
   args = orchestrator_args;
   acceptedOutput = ["stdio"];
   inherit mkExport mkImport mkClean;
};
}
