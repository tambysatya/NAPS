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
        let
            ip = config.naps.topology.vms.${utils.envHostUID env}.ip;
            scriptFile = pkgs.writeText "content-${commandName}" script;
            remoteCommand =
                if utils.isContainer env
                    then "nixos-container run ${lib.escapeShellArg (utils.envUID env)} -- bash -s"
                    else "bash -s";
        in 
            pkgs.writeShellScript commandName
                 ''
                    set -x
                    ssh root@${ip} \
                        -p ${lib.toString port} \
                        "${remoteCommand} ${script} $(printf "%q " "$@")" \
                '';

                
        /*
        in pkgs.writeShellScript
                commandName
                ''
                    ssh root@${ip} \
                        -p ${lib.toString port} \
                        '${remoteCommand}' \
                        < ${scriptFile}
                '';
        */

    /* Texts wrapppers */
    YELLOW="\\e[33m";
    NC="\\e[0m";   # No Color
    yellow = str: "${YELLOW}${str}${NC}";
    BOLD="\\033[1m";
    bold = str: "${BOLD}${str}\\033[22m";

in
utils // {
    inherit mkSSHCommand;
    inherit yellow bold;
}
