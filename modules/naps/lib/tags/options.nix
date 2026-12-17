{lib, inputs, ...}:

let
    types = lib.types;
    tag = types.submodule {
        options = {
            documentation = lib.mkOption {
                description = "Documentation of the tag";
                type = types.str;
            };
            type = lib.mkOption {
                description = "Tag configuration";
                type = types.anything;
            };
        };
    };
in {
    options.naps.lib.tags = lib.mkOption {
        description = "Tags bring customization between different instances of the same service";
        type = types.attrsOf tag;
        default = {};
    };
}
