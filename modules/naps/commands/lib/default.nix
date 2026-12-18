{flakeRoot, inputs, lib, config, pkgs, ...}:
let
    utils = import "${flakeRoot}/lib" {inherit lib inputs;};

    /* Runs a command on a remote environment */
    mkSSHCommand =
        commandName:
        {
            env,
            port ? 22,
            script,
        }:
        let
            ip = config.naps.topology.vms.${utils.envHostUID env}.ip;
            scriptFile = pkgs.writeText "content-${commandName}" script;

            remoteCommand =
                if utils.isContainer env
                then "nixos-container run ${lib.escapeShellArg (utils.envUID env)} --"
                else "";

        in
        pkgs.writeShellScript commandName ''
            ssh root@${ip} -p ${lib.toString port} \
                ${lib.escapeShellArg remoteCommand} \
                bash -s -- "$@" \
                < ${scriptFile}
        '';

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
