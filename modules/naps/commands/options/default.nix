{flakeRoot, lib, inputs,config,...}:

/* Summarize all the commands of the naps tool */

let
    types = lib.types // (import "${flakeRoot}/lib/types" {inherit lib inputs;});
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};

    assets = types.submodule {
        options = {
            generate = lib.mkOption {
                description  = "Generates all the assets of the infrastructure";
                type = types.str;
                default = config.naps.assets.outputs.scripts.generate;
            };
            upload = lib.mkOption {
                description = ''
                    Uploads and install the assets on an environment using ssh
                    Map ServiceUID Script
                '';
                type = types.attrsOf types.str;
                default = {};
            };
        };
    };
    instances = types.submodule {
        options = {
            shutdown = lib.mkOption {
                description  = ''
                    Shutdown a given service instance (and all its dependencies).
                    Map ServiceUID Script
                '';
                type = types.attrsOf types.str;
                default = {};
            };
            backup = lib.mkOption {
                description = "Backups the persistent data. Map ServiceUID Script";
                type = types.attrsOf types.str;
                default = {};
            };
            restart = lib.mkOption {
                description = "Restarts a given service instance. Map ServiceUID Script";
                type = types.attrsOf types.str;
                default = {};
            };
        };
    };
    vms = types.submodule {
        options = {
            shutdown = lib.mkOption {
                description  = ''
                    Shutdown a given virtual-machine
                    Map VMName Script
                '';
                type = types.attrsOf types.str;
                default = {};
            };
            update = lib.mkOption {
                description = "Update a virtual machine configuration and refresh its secrets";
                type = types.attrsOf types.str;
                default = {};
            };
            reboot = lib.mkOption {
                description = "Reboots a virtual machine";
                type = types.attrsOf types.str;
                default = {};
            };
        };
    };
    subcommands = types.submodule {
        options = {
            assets = lib.mkOption {
                description  = "Assets-related scripts";
                type = assets;
            };
            instances = lib.mkOption {
                description  = "ServiceInstances administration";
                type = instances;
            };
            vms = lib.mkOption {
                description  = "Virtual-Machines administration";
                type = vms;
            };

        };
    };


in {

options.naps.commands = lib.mkOption {
    description = "All the commands used in the naps command line tool";
    type = subcommands;
};

}
