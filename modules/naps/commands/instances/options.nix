{flakeRoot, lib, inputs,config, pkgs, ...}:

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
                type = types.attrsOf types.str; #TODO replace types.path
                default = {};
            };
            backup = lib.mkOption {
                description = "Backups the persistent data. Map ServiceUID (Map RuleName Script)";
                readOnly = true;
            };
            restart = lib.mkOption {
                description = "Restarts a given service instance. Map ServiceUID Script";
                type = types.attrsOf types.path;
                default = {};
            };
        };
    };
in {

options.naps.commands.subcommands.instances= lib.mkOption {
    description  = "ServiceInstances administration";
    type = instances;
};
}


