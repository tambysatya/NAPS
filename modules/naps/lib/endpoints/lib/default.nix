{flakeRoot, lib, inputs,...}:

let

    utils = import "${flakeRoot}/lib" {inherit lib inputs;};


    backendConfig = 
        vmname: 
        ep@{hostname, port, globalPort ? null,...}:  # globalPort: default port if the endpoint is not hosted locally. Identicial to port if not specified
        i: ins@{name, value}: 
        let 
            env = utils.insEnv value;
            ip = if utils.envUID env == vmname then "127.0.0.2" else utils.envIP env;
            # if not hosted locally OR if the global port is set, use the global port
            tgtPort = if utils.envHostUID env != vmname && globalPort != null then globalPort else port;
        in "\tserver ${name}_tcp_${lib.toString tgtPort} ${ip}:${lib.toString tgtPort} check ${lib.optionalString (i > 1) "backup"}";
    backendsConfig = vmname: ep: instances:
        let sorted = lib.sort (attr: attr': attr.value.priority > attr'.value.priority) (lib.attrsToList instances);
        in lib.concatStringsSep "\n" (lib.imap (backendConfig vmname ep) sorted);

    bindConfig = vmname: ep@{port,...}: instances:
        let getIP = _: ins@{deployement, ...}:
                if utils.envUID deployement == vmname 
                then "127.0.0.1:${lib.toString port}" 
                else "${deployement.host.privateHostAddress}:${lib.toString port}"; 
        in utils.concatMapAttrsStringsSep 
            ", " 
            getIP
            instances;



in 

utils // {
    inherit backendsConfig bindConfig;
}
