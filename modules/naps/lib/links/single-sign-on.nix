{flakeRoot, lib, inputs, config, pkgs, ...}:

let
    utils = import "${flakeRoot}/lib" {inherit lib inputs;};
    types = lib.types // import "${flakeRoot}/lib/types" {inherit lib inputs;};
    hostname = "auth.${config.naps.topology.domain}";
    port = 8000;
in {

naps.lib.links.single-sign-on = {
    accessuid = _: "<access>";
    access = types.submodule { # TODO : specify more informations + shared secrets ?
        options = {inherit (types) reload;};
    };
    endpoints.https= [
        {inherit hostname port; extraArgs = {tls = "termination";};}
    ];
};
}
