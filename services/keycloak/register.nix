{lib, inputs, pkgs, config, ...}:

let 
    hostname = "auth.${config.naps.topology.domain}";
    port = 8000;

    owner="root";
    reload = ["keycloak.service"];

in 
{

naps.services.keycloak = {
    path = ./.;
    provides = ["single-sign-on"];
    users.keycloak = {service ="keycloak"; uid=10002;};
    assets."plain" = {
            # WARNING: keycloak initial password is stored in plain text TODO add a warning
            "keycloak-initial-admin.key" = {
                generateArgs = {opensslSize = 64; opensslType = "base64";};
                installArgs = {inherit owner;};
                inherit reload;
            };
    };
    
    links = {
        postgres = [
            {database="keycloak"; inherit owner reload;}
        ];  
    };
    endpoints.https = [
        {inherit hostname port; extraArgs = {tls = "termination";};}
    ];
    configureListen = addr: {
        services.keycloak.settings.http-host = addr;
    };
    maintenance = {
        enable-maintenance-mode = pkgs.writeShellScript "keycloak-stop" "systemctl stop keycloak.service";
        disable-maintenance-mode = pkgs.writeShellScript "keycloak-start" "systemctl start keycloak.service";
    };
};

}

