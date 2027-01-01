{lib, inputs, config,...}:

let

in
{
naps.services.step-renew = {
    path = ./.;
    links = {"ssl-ca"=[{reload = ["step-renew.service"];}];};
    configureListen = addr: {}; # no listening service
    maintenance = {
        enable-maintenance-mode = "systemctl stop step-renew.service";
        disable-maintenance-mode = "systemctl start step-renew.service";
    };

};
}
