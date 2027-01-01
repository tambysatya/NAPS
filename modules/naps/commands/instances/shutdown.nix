{flakeRoot, lib, inputs, config, pkgs, ...}:

/* Shutdown a service and all services depending on it */

let
    utils = import ../lib {inherit flakeRoot inputs lib config pkgs;};


    develop = 
        starting_node:
        let develop' =
                insUID: visited: 
                if builtins.hasAttr insUID visited
                then {result = []; inherit visited;}
                else 
                    let node = config.naps.dependencies.graph.${insUID};
                        visited' = visited // {${insUID} = true;};
                        nexts = builtins.filter (uid: ! builtins.hasAttr uid visited') (builtins.attrNames node.nexts);
                        recursion = lib.foldl' f {visited = visited'; result = [];} nexts;
                        f = acc: uid: 
                            let ret = develop' uid acc.visited;
                            in {result = acc.result ++ ret.result; inherit (ret) visited;};
                    in {result = recursion.result ++ [insUID]; inherit (recursion) visited;};
        in (develop' starting_node {}).result;

    mkScript =
        command-name: # attrName of service.maintenace
        reverse: #if set to true, the topsort is reversed
        insUID: _:
        let topsort = if reverse then lib.reverseList (develop insUID) else develop insUID;
            genScript = uid:
                let ins = config.naps.envs.instances.${uid};
                    env = utils.insEnv ins;
                    cmd = config.naps.services.${ins.is}.maintenance.${command-name};
                in lib.optionalString (cmd != null) ''
                    ${utils.mkSSHCommand command-name {inherit env; script = cmd;}} # processing ${uid}
                '';
        in pkgs.writeShellScriptBin "${insUID}-${command-name}" (lib.concatMapStringsSep "\n" genScript topsort);

in {
    config.naps.commands.subcommands.instances.shutdown = lib.mapAttrs (mkScript "enable-maintenance-mode" false) config.naps.envs.instances;
    config.naps.commands.subcommands.instances.restart = lib.mapAttrs (mkScript "disable-maintenance-mode" true) config.naps.envs.instances;
}


