{flakeRoot, inputs, lib, config, pkgs, ...}:
let
    utils = import "${flakeRoot}/lib" {inherit lib inputs;};

    /* Runs a command on a remote environment */
    mkSSHCommand = 
        commandName: 
        {
            env, # : DeployementEnv 
            port ? 22,  
            script, # : Text
        }:
        let env = config.naps.envs.all.${envuid};
            ip = config.naps.topology.vms.${utils.envHostUID env}.ip; 
            scriptFile = pkgs.writeText commandName script;
            remoteCommand = 
                if utils.isContainer env
                    then "nixos-container run ${lib.escapeShellArg (utils.envUID env)} -- bash -s";
                    else "bash -s"
        in if utils.isContainer env
            then ""
            else "ssh root@${ip} -p ${lib.toString port} '${remoteCommand}' < ${scriptFile}";

in
utils // {
    inherit mkSSHCommand;
}
