{flakeRoot, lib, inputs,config, pkgs, ...}:

/* Summarize all the commands of the naps tool */

let
    types = lib.types // (import "${flakeRoot}/lib/types" {inherit lib inputs;});
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};

    instances = types.submodule {
        options = {
            shutdown = lib.mkOption {
                description  = ''
                    Shutdown a given service instance (and all its dependencies).
                    Map ServiceUID Script
                '';
                type = types.attrsOf types.path;
                default = {};
            };
            backup = lib.mkOption {
                description = "Backups the persistent data. Map ServiceUID (Map RuleName Script)";
                default = config.naps.migrations.perInstance; #TODO ssh
            };
            restart = lib.mkOption {
                description = "Restarts a given service instance. Map ServiceUID Script";
                type = types.attrsOf types.path;
                default = {};
            };
        };
    };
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
        };
    };
    infrastructure = types.submodule {
        options = {
            generate-assets = lib.mkOption { 
                description = ''
                    Generates all the infrastructure assets
                '';
                type = types.path;
                default = pkgs.writeShellScript "generate-assets.sh" config.naps.assets.outputs.scripts.generate;
            };
        };
    };
    subcommands = types.submodule {
        options = {
            /*
            assets = lib.mkOption {
                description  = "Assets-related scripts";
                type = assets;
            };
            */
            instances = lib.mkOption {
                description  = "ServiceInstances administration";
                type = instances;
            };
            vms = lib.mkOption {
                description  = "Virtual-Machines administration";
                type = vms;
            };
            infra = lib.mkOption {
                description = "Subcommands controling the entire infrastructure";
                type = infrastructure;
            };
            help = lib.mkOption {
                description = "NAPS help";
                type = types.str;
                default = ''
                    cat <<-EOF
                    Usage: naps <command>

                    Commands:
                        instances: Instance-specific commands
                        vms : VM-specific commands
                        infra : Global commands (genreate-assets,...)
                    EOF
                '';
                /*
                default = ''
                    cat <<-EOF
                    Usage: naps <command>

                    Commands:
                        init: initializes an infrastructure using a standard template
                        plan: Show infrastructure changes
                        apply: Deploy infrastrucure

                    It is possible to perform a specific task of the deployement using the following commands:
                        check: checks if the infrastructure is coherent
                        build <assets|domains|iso>: Generates the assets, terraform domains or self-install iso
                        provisioner <upload|run>: Uploads the secrets on the provisioning server or starts the services
                        deploy [tofu| rebuild]: Deploys the terraform or the nixos config (both if empty)
                        update <vm>: build and deploy the configuration of a specific vm
                    EOF
                '';
                */
            };

        };
    };


in {

options.naps.commands.subcommands = lib.mkOption {
    description = "All the commands used in the naps command line tool";
    type = subcommands;
};
options.naps.commands.main = lib.mkOption {
    description = "The main script.";
    type = types.path;
};

}
