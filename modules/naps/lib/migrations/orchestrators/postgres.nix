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
    mkSave = 
        orchestrator_args@{databases,...}:
        backend_args:
        backend@{read, write, clean, ...}:
        instanceUID:
        ''
         pg_dumpall -U postgres --globals-only \
                  > ${write backend_args instanceUID (globalObjectsNames instanceUID)}
         ${lib.concatMapStringsSep "\n"
            (database:
            ''
                pg_dump -U postgres -Fc "${database}" \
                    | ${write backend_args instanceUID database}
            '')
            databases}
        '';
    mkRestore = 
        orchestrator_args@{databases,...}:
        backend_args:
        backend@{read, write, clean, ...}:
        instanceUID:
        ''
            ${read backend_args instanceUID (globalObjectsNames instanceUID)} > psql -U postgres -d postgres
            ${lib.concatMapStringsSep "\n"
                (database:
                ''
                ${read backend_args instanceUID  database} \
                    | pg_restore -U postgres -d ${database}
                '')

                databases}
        '';
    mkClean = 
        orchestrator_args@{databases,...}:
        backend_args:
        backend@{read, write, clean, ...}:
        instanceUID:

        ''
            ${clean backend_args (globalObjectsNames instanceUID)}
            ${lib.concatMapStringsSep "\n"
                (database: clean backend_args instanceUID database)
                databases}
        '';

in {
config.naps.lib.migrations.orchestrators.postgres = {
   documentation = "Orchestrator generating and restoring stdio flux using pg_dump and pg_restore. Outputs the global objects as well";
   args = orchestrator_args;
   acceptedOutput = ["stdio"];
   inherit mkSave mkRestore mkClean;
};
}
