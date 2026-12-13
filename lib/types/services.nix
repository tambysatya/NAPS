
{lib, inputs,...}:

let
    utils = import ../default.nix {inherit lib inputs;};
    users = import ./users.nix {inherit lib inputs;};
    filestypes= import ./files.nix {inherit lib inputs;}; 
    deployement = import ./deployement.nix {inherit lib inputs;};
    nettypes= import ./network.nix {inherit lib inputs;}; 
    endpointstypes = import ./endpoints.nix {inherit lib inputs;};
    links = import ./links.nix {inherit lib inputs; };
    volumes = import ./volumes.nix {inherit lib inputs;};
    assets = import ./assets.nix {inherit lib inputs;};
    types = lib.types // filestypes // nettypes // endpointstypes // volumes // assets // links // deployement // users;


    serviceOptions = types.submodule {
            options = {
                provides =  lib.mkOption {
                    description = "List of links provided by this service";
                    type = types.listOf types.str;
                    default = [];
                };

                path = lib.mkOption {
                    description = "Path to the configuration file";
                    type = types.path;
                    example = "./default.nix";
                };
                users = lib.mkOption {
                    description = "Attrset of service users";
                    type = types.attrsOf types.user;
                    default ={};
                };
                persistent = lib.mkOption {
                    description = "Persistent directories, managed by the service. The napsstructure must explicitely declare a persistent storage for each of them";
                    type = types.attrsOf types.resource;
                    default = {};
                };
                backups = lib.mkOption {
                    description = ''
                        Generate a script to backup all the persistent resources given a specific backend
                        Type: backup_name -> backup_backend -> backend_config -> backupScripts
                        where backup_name is any name (usually the instanceUID) 

                        backupBackend: A library describing how to store (extract) a stream from (into) stdio. See naps.lib.backups.options
                        backendConfig: the configuration of the backend (must be of the type specified by the backend)
                        backupScripts: How to backup (restore) the data of the service. It includes commands that pipes the backup into the functions described in backupBackend. See lib.types.volumes
                    '';
                    type = types.nullOr (types.functionTo (types.functionTo (types.functionTo types.backupScripts)));
                    default = null;
                };
                endpoints = lib.mkOption {
                    description = "Various endpoints exposed by the service";
                    type = types.attrsOf (types.listOf types.endpoint);
                    default = {};
                };
                assets = lib.mkOption {
                    description = ''
                        Files placed in the store (config files, strings, encrypted password), grouped by providers.
                        Should be of the form <filename/dirname> = {...}
                        Map Provider (Map AssetName Asset)
                        Note that the installation path is defaulted to <secretPath>/<assetName>
                    '';
                    type = types.attrsOf (types.attrsOf types.asset);
                    default = {};

                };
                links = lib.mkOption {
                    description = "Dependencies across the other services of the napsstructure: Map Type  [Access]";
                    type = types.attrsOf (types.listOf types.access) ;
                    default = {};
                };
                configureListen = lib.mkOption {
                    description = "A function to sets the listening IP(s) address(es). Mandatory if endpoints are provided. Note that the prefix config. should NOT be specified. Address -> AttrSet";
                    type = types.nullOr (types.functionTo types.attrs);
                    default = null;
                    example = "addr: {services.darkhttpd.address = addr;}";
                };
                instances = lib.mkOption {
                    description = "Map InstanceName ServiceInstance";
                    internal = true;
                    type = types.attrsOf types.serviceInstance;
                    default = {};
                };

            };
    };

in {
    inherit serviceOptions;
}
