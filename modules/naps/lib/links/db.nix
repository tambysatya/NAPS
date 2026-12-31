{flakeRoot, lib, inputs, config, pkgs, ...}:

let
    utils = import "${flakeRoot}/lib" {inherit lib inputs;};
    types = lib.types // import "${flakeRoot}/lib/types" {inherit lib inputs;};
    access = types.submodule {
        options = {
            database = lib.mkOption {
                description = "Database name";
                type = types.str;
            };
            inherit (types) owner reload;
        };
    };
    
    mkAssets = env: hosts: access: {
        password = {
            "${utils.db_key access}" = {
                asset = {
                    generateArgs = {opensslSize = 64; opensslType = "base64";};
                    installArgs = {inherit (access) owner; group="postgres"; mode = "440";};
                    inherit (access) reload;
                };
                recipients = [(utils.envUID env)] ++ map utils.envUID hosts;
            };
        };
    };

    storesData =
        {
            orchestrator = "postgres-link"; # TODO use a different orchestrator that outputs only the databases of the link (not the global symbols nor the other databases)
            mkConfig = accesses: # [ access ]
                {
                    databases = map (builtins.getAttr "database") accesses;
                };
        };

in {

naps.lib.links.postgres = {
    inherit access;
    endpoints.tcp = [
        {hostname = "postgres.${config.naps.topology.domain}"; port = 5432;}
    ];
    assets = mkAssets;
    accessuid = utils.db_root;
    waitLinkUp =  
        ''
        until ${pkgs.postgresql}/bin/pg_isready -h postgres.${config.naps.topology.domain} -p 5432; do
            sleep 1
        done
        echo "Connected to postgres"
        '';
    inherit storesData;
};
}

