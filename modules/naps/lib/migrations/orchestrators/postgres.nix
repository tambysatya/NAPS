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
       {globalCommand ? null, perdbCommand}:
       orchestratorArgs@{databases,...}:
       instanceUID:
       callback: # data_ref -> restore_command -> script
       pkgs.writeShellScriptBin scriptName
       ''
         ${lib.optionalString (globalCommand != null) (callback (globalObjectsNames instanceUID) globalCommand)}
         ${lib.concatMapStringsSep "\n"
            (database:
             callback database (perdbCommand database))
            databases}
       '';
    mkExport = 
        mkScript     
            "postgres-backup-export"
            {globalCommand = "${lib.getExe pkgs.sudo} -u postgres ${pkgs.postgresql}/bin/pg_dumpall -U postgres --globals-only";
             perdbCommand = database: "${lib.getExe pkgs.sudo} -u postgres ${pkgs.postgresql}/bin/pg_dump -U postgres -Fc ${database}";};
    mkImport = 
        mkScript 
            "postgres-backup-import"
            {globalCommand = "${lib.getExe pkgs.sudo} -u postgres ${pkgs.postgresql}/bin/psql -U postgres -d postgres";
             perdbCommand = database: "${lib.getExe pkgs.sudo} -u postgres ${pkgs.postgresql}/bin/pg_restore -U postgres -d ${database}";};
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
     mkExportLink = 
        mkScript     
            "postgres-backup-export"
            {perdbCommand = database: "${lib.getExe pkgs.sudo} -u postgres ${pkgs.postgresql}/bin/pg_dump -U postgres -Fc ${database}";};
    mkImportLink = 
        mkScript 
            "postgres-backup-import"
            {perdbCommand = database: "${lib.getExe pkgs.sudo} -u postgres ${pkgs.postgresql}/bin/pg_restore -U postgres -d ${database}";};
    mkCleanLink = 
       orchestratorArgs@{databases,...}:
       instanceUID:
       callback: # data_ref -> script
       pkgs.writeShellScriptBin "postgres-backup-clean"
       ''
         ${lib.concatMapStringsSep "\n"
            (database:
             callback database)
            databases}
       '';



    
 

in {
config.naps.lib.migrations.orchestrators.postgres = {
   documentation = "Orchestrator generating and restoring stdio flux using pg_dump and pg_restore. Outputs the global objects as well";
   args = orchestrator_args;
   inherit mkExport mkImport mkClean;
};
config.naps.lib.migrations.orchestrators.postgres-link = {
   documentation = "Orchestrator generating and restoring stdio flux using pg_dump and pg_restore. Does not outputs the global objects as well. Use this orchestrator to backup a subset of the databases. If you want to backup the entire postgres data, use the postgres orchestrator instead, which will also save the global objects.";
   args = orchestrator_args;
   mkExport = mkExportLink;
   mkImport = mkImportLink;
   mkClean = mkCleanLink;
};
}
