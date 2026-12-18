{flakeRoot, lib, inputs,config, pkgs, ...}:

let
    types = lib.types // (import "${flakeRoot}/lib/types" {inherit lib inputs;});
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};

    vms = types.submodule {
        options = {
            /*
            shutdown = lib.mkOption {
                description  = ''
                    Shutdown a given virtual-machine
                    Map VMName Script
                '';
                type = types.attrsOf types.path;
                default = {};
            };
            update = lib.mkOption {
                description = "Update a virtual machine configuration and refresh its secrets";
                type = types.attrsOf types.path;
                default = {};
            };
            reboot = lib.mkOption {
                description = "Reboots a virtual machine";
                type = types.attrsOf types.path;
                default = {};
            };
            */
            install-assets = lib.mkOption { 
                description = ''
                    Uploads and install the assets on an environment using ssh
                    Map VMName Script
                '';
                type = types.attrsOf types.path;
                default = {};
            };
            rebuild = lib.mkOption {
                description = ''
                    Rebuilds the configuration of the vm
                    Map VMName Script
                '';
                type = types.attrsOf types.path;
                default = {};
            };
        };
    };
in {

options.naps.commands.subcommands.vms = lib.mkOption {
    description  = "Virtual-Machines administration";
    type = vms;
};
}


