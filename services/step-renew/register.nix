{lib, inputs, config, pkgs, ...}:

let

in
{
naps.services.step-renew = {
    path = ./.;
    links = {"ssl-ca"=[{reload = ["step-renew.service"];}];};
    configureListen = addr: {}; # no listening service
    maintenance = {
        enable-maintenance-mode = pkgs.writeShellScript "step-renew-stop" "systemctl stop step-renew.service";
        disable-maintenance-mode = pkgs.writeShellScript "step-renew-start" "systemctl start step-renew.service";
    };

};
}
