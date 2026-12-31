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
        insUID: _:
        let topsort = develop insUID;
            genScript = uid:
                "shutdown ${uid}"; #TODO test
        in lib.concatMapStringsSep "\n" genScript topsort;
in {
    config.naps.commands.subcommands.instances.shutdown = lib.mapAttrs mkScript config.naps.envs.instances;
}


