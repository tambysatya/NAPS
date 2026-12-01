{flakeRoot, lib, inputs, pkgs, config,...}:
let
    types = import "${flakeRoot}/lib/types" {inherit inputs lib;};

    utils = import "${flakeRoot}/lib" {inherit inputs lib;};

in
{
    options.naps.outputs.systems = lib.mkOption {
            description = "System configurations";
            type = types.attrsOf types.deferredModule;
            default = {};
    };
    options.naps.outputs.domains= lib.mkOption {
        description = "Generated Terranix configurations";
        #type = types.attrsOf config;
        type = types.extraConfigType;
        default = {};
    };
    options.naps.outputs.iso= lib.mkOption {
        description = "Bootstrap ISO config";
        #type = types.attrsOf config;
        type = types.extraConfigType;
        default = {};
    };
}
