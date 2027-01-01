/* Exposed API to register modules informations */
{flakeRoot, lib,inputs, config, ...}:
let libtypes = lib.types;
    utils = import "${flakeRoot}/lib" {inherit lib inputs;};
    napstypes = import "${flakeRoot}/lib/types" {inherit lib inputs;};
    types = libtypes // napstypes;

    checkService =
        srvname: srvconf@{persistent, migration,...}:
            assert (! (persistent != {} && (migration== null))) || builtins.trace ("Warning: ${srvname} has persistent resources but does not describe a migration orchestrator") true;
            srvconf;

    migrationOrchestrator = types.submodule {
        options = {
            orchestrator = lib.mkOption {
                description = "Name of the orchestrator";
                type = types.str;
            };
            config = lib.mkOption {
                description = "Config of the orchestrator. Should match the type specified in naps.lib.orchestrator.<selected_orchestrator>";
                type = types.anything;
            };
        };
    };

    commands = types.submodule {
        options = {
            enable-maintenance-mode = lib.mkOption {
                description = "How to enable the maintenance mode. Usually triggered prior to any backup (or when a dependency is in maintenance mode)";
                type = types.nullOr types.path;
                default = null;
                apply = x: assert (x != null) || builtins.trace ("Warning: enable-maintenance-mode: not specified") true; x;
            };
            disable-maintenance-mode = lib.mkOption {
                description = "How to disable the maintenance mode. Usually triggered prior to any backup (or when a dependency is in maintenance mode)";
                type = types.nullOr types.path;
                default = null;
                apply = x: assert (x != null) || builtins.trace ("Warning: disable-maintenance-mode: not specified") true; x;
            };
        };
    };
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
                migration = lib.mkOption {
                    description = ''
                        Specifies the migration orchestrator for persistent data. See naps.lib.migrations.orchestrators for more details.
                    '';
                    type = types.nullOr migrationOrchestrator;
                    default = null;
                    apply = x:
                        assert (x == null || builtins.hasAttr x.orchestrator config.naps.lib.migrations.orchestrators) || throw "Unknown migration orchestrator ${x.orchestrator}.";
                        x;
                };
                maintenance = lib.mkOption {
                    description = "Some maintenance commands";
                    type = commands;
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


in
{
   options.naps.services = lib.mkOption {
        description = "Services resources";
        type = lib.types.attrsOf serviceOptions;
        apply = lib.mapAttrs checkService;
   };

}
