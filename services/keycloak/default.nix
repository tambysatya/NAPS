{flakeRoot, lib, inputs, config, pkgs, path, naps,...}:



let
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};
    servicevhost = "auth.${naps.topology.domain}";
    serviceaddr = "127.0.0.1";
    serviceport = 8000;
in {
    config = 
        {

                services.keycloak = {
                  enable = true;
                  initialAdminPassword = builtins.readFile "${path}/.secrets/git/keycloak-initial-admin.key";

                  database = {
                    passwordFile = "/var/lib/secrets/db-keycloak.key";
                    useSSL = true;
                    host = "postgres.${naps.topology.domain}";
                    caCert = "/etc/intermediate_ca.crt";
                    createLocally = false;
                  };
                  settings = {
                    hostname = servicevhost;
                    #http-host = serviceaddr;
                    http-port = serviceport;
                    proxy-headers = "xforwarded";
                    http-enabled = true;
                    truststore-paths = "/etc/root_ca.crt";
                    
                  };
                };
           };
}
