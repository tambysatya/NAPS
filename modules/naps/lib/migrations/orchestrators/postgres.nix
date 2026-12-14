{flakeRoot, inputs, config, lib, pkgs,...}:
let
    types = import "${flakeRoot}/lib/types" {inherit inputs lib;};
    orchestrator_args = types.submodule {
        options = {
            instanceUID = lib.mkOption {
                description = "postgres service instance unique identifier";
                type = types.str;
            };
            databases = lib.mkOption {
                description = "databases name to be exported";
                type = types.listOf types.str; #TODO attrsOf instead of list ? To pass specific migration options for each database ?
                default = null;
                apply = lib.unique;
            };
        };
    };

    #standardisation of names
    backupDBName = instanceUID: database: "${instanceUID}-db-${database}"; 
    globalObjectsNames = instanceUID: "${instanceUID}-global";
    mkSave = 
        orchestrator_args@{instanceUID, databases,...}:
        backend_args:
        backend@{read, write, clean, ...}:
        ''
         pg_dumpall -U postgres --globals-only \
                  > ${write backend_args (globalObjectsNames instanceUID)}
         ${lib.concatMapStringsSep "\n"
            (database:
            ''
                pg_dump -U postgres -Fc "${database}" \
                    | ${write backend_args (backupDBName instanceUID database)}
            '')
            databases}
        '';
    mkRestore = 
        orchestrator_args@{instanceUID, databases,...}:
        backend_args:
        backend@{read, write, clean, ...}:
        ''
            ${read backend_args (globalObjectsNames instanceUID)} > psql -U postgres -d postgres
            ${lib.concatMapStringsSep "\n"
                (database:
                ''
                ${read backend_args (backupDBName instanceUID database)} \
                    | pg_restore -U postgres -d ${database}
                '')

                databases}
        '';
    mkClean = 
        orchestrator_args@{instanceUID, databases,...}:
        backend_args:
        backend@{read, write, clean, ...}:

        ''
            ${clean backend_args (globalObjectsNames instanceUID)}
            ${lib.concatMapStringsSep "\n"
                (access: clean backend_args (backupDBName access))
            databases}
        '';

in {
config.naps.lib.migrations.orchestrators.postgres = {
   args = orchestrator_args;
   acceptedOutput = "stdio";
   inherit mkSave mkRestore mkClean;
};
}
