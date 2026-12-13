{lib, inputs, config,...}:

let

in
{
naps.services.step-renew = {
    path = ./.;
    links = {"ssl-ca"=[{reload = ["step-renew.service"];}];};
    configureListen = addr: {}; # no listening service
};
}
