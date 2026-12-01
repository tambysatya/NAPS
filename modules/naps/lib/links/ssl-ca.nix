{flakeRoot, lib, inputs, config, pkgs, ...}:

let
    utils = import "${flakeRoot}/lib" {inherit lib inputs;};
    types = lib.types // import "${flakeRoot}/lib/types" {inherit lib inputs;};

    hostname = "ca.${config.naps.topology.domain}";
    port = 8443;

in {

naps.lib.links.ssl-ca = {
    accessuid = _: "<access>";
    access = types.submodule {
        options = {inherit (types) reload;};
    };
    endpoints.https= [
        {inherit hostname port; extraArgs = {tls = "passthrough";};}
    ];
};
}
