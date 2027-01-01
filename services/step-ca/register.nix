{lib, inputs, config,...}:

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
        enable-maintenance-mode = "systemctl stop step-ca.service";
        disable-maintenance-mode = "systemctl start step-ca.service";
    };

};
}

