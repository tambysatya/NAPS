{flakeRoot, lib, inputs, pkgs, config, naps, envuid, path, ...}:

let 
    utils = import "${flakeRoot}/lib" {inherit lib inputs;};

    tls_assets = naps.assets.perEnv.${envuid}.tls or {};
    assetToCert = 
        assetname: asset@{generateArgs, installArgs, reload}:
        {
            inherit (generateArgs) hostname;
            inherit (installArgs) sslFormat;
            inherit reload;
        };

in lib.mkIf (tls_assets != {}) {
    services.step-renew = {
        enable = true;
        caURL = "ca.${naps.topology.domain}";
        caFingerprint = builtins.readFile "${path}/.secrets/git/fingerprint";
        certs = lib.mapAttrsToList assetToCert tls_assets;
    };
}


