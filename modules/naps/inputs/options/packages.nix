{flakeRoot, lib, inputs,config,...}:

/* Defines extra-packages to be installed in each configuration */

let
    types = lib.types // (import "${flakeRoot}/lib/types" {inherit lib inputs;});
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};
in {
    options.naps.inputs.packages = lib.mkOption {
        description = ''
            A set of extra packages to be installed on each configuration
            type: Map EnvUID [Path]
        '';
        type = types.attrsOf (types.listOf types.path);
        apply = lib.mapAttrs (_: lib.unique);
    };
}


