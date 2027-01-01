{inputs, config, lib, pkgs,...}:

let
 
    topology= config.naps.topology;
    hostname = "nextcloud.${topology.domain}";
    owner = "nextcloud";
    reload = ["phpfpm-nextcloud.service" "nextcloud-setup.service"];

    endpoints = [{
                   hostname = hostname;
                   port = 80; 
                   extraArgs = {tls = "termination";};
                 }];
in {

naps.services.nextcloud = {
    path = ./.;
    users.nextcloud = {service="nextcloud"; uid=10003;};
    assets."password" = {
            "nextcloud-admin.key" = {
                generateArgs = {opensslType = "base64"; opensslSize=64;};
                installArgs = {inherit owner;};
                reload = ["phpfpm-nextcloud.service"];
            };
    };
    links = {
        postgres = [
            {database = "nextcloud"; inherit owner reload;}
        ];
        s3 = [
            {bucket = "nextcloud"; inherit owner reload;}
        ];
        single-sign-on = [
            {inherit reload;}
        ];
    };
    persistent = {
        "/var/lib/nextcloud/config" = {shareable=true; inherit owner reload;};
        "/var/lib/nextcloud/data" = {shareable=true; inherit owner reload;};
        "/var/lib/nextcloud/store-apps" = {shareable=true; inherit owner reload;};
    };
    endpoints.https = endpoints;
    configureListen = addr: {
        services.nginx.virtualHosts.${hostname}.listen = [ {inherit addr; port=80;}];
    };

    migration = {
        orchestrator = "tar";
        config.directories =  ["/var/lib/nextcloud/config" "/var/lib/nextcloud/data" "/var/lib/nextcloud/store-apps"];
    };
    maintenance = {
        enable-maintenance-mode = pkgs.writeShellScript "nextcloud-maintenance-on" "/run/current-system/sw/bin/nextcloud-occ maintenance:mode --on";
        disable-maintenance-mode = pkgs.writeShellScript "nextcloud-maintenance-off" "/run/current-system/sw/bin/nextcloud-occ maintenance:mode --off"; #TODO check if the path is correct
    };

};

}

