{lib, inputs,  pkgs, config, ...}:

let 

    topology = config.naps.topology;
    hostname = "openldap.${topology.domain}";
    owner = "openldap";
    reload = ["openldap.service"];
in {

naps.services.openldap = {
    provides = ["ldap"];
    path = ./.;
    users.openldap = {service="openldap"; uid=10004;};
    assets."tls" = {
        ${hostname} = {
            generateArgs = {inherit hostname;};
            installArgs = {inherit owner;};
            inherit reload;
        };
    };
    links = {
        ldap = [
            {olcRootDN ="cn=admin"; inherit owner reload;} #TODO add the suffix
        ];
    };

    persistent = {
        "/var/lib/openldap/data" = {inherit owner reload;};
    };

    configureListen = addr: {
        services.openldap.urlList = ["ldap://${addr}" "ldaps://${addr}" "ldapi://"];
    };
    maintenance = {
        enable-maintenance-mode = pkgs.writeShellScript "openldap-stop" "systemctl stop openldap.service";
        disable-maintenance-mode = pkgs.writeShellScript "openldap-start" "systemctl start openldap.service";
    };
};

}

