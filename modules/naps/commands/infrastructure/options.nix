{flakeRoot, lib, inputs,config, pkgs, ...}:

let
    types = lib.types // (import "${flakeRoot}/lib/types" {inherit lib inputs;});
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};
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
in {

options.naps.commands.subcommands.infra = lib.mkOption {
    description = "Subcommands controling the entire infrastructure";
    type = infrastructure;
};
}


