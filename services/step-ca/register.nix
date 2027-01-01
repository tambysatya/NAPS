{lib, inputs, config, pkgs,...}:

let 
    topology = config.naps.topology;
    secrets = {
        names = ["ca-password.key"  "intermediate_ca_key"];
        owner = "step-ca";
        kind = {provider = "step";};
    };

in
{
naps.services.step-ca = {
    path = ./.;
    provides = ["ssl-ca"];
    users.step-ca = {service="step-ca"; uid=10006;};
    assets."step-ca" = {
        "step-ca" = {
            reload = ["step-ca.service"];
        };
    };
    configureListen = addr: {
        services.step-ca.address = addr;
    };
    maintenance = {
        enable-maintenance-mode = pkgs.writeShellScript "step-ca-stop" "systemctl stop step-ca.service";
        disable-maintenance-mode = pkgs.writeShellScript "step-ca-start" "systemctl start step-ca.service";
    };

};
}

