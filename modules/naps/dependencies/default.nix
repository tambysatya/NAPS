{flakeRoot, lib, inputs, config, path, pkgs,...}:
let
    utils = import "${flakeRoot}/lib" {inherit lib inputs;};

    generateEdges = 
        insuid: {dependsOn, requiredBy}:
        let
            processDepends = prev: {
                nexts.${prev} = [insuid];
                prevs.${insuid} = [prev];
            };
            processRequired = next: {
                nexts.${insuid} = [next];
                prevs.${next} = insuid;
            };
        in lib.mkMerge (map processDepends dependsOn ++ map processRequired requiredBy);
    generateGraph = 
        insuid: _:
        let
            nxts = config.naps.dependencies.ir.nexts.${insuid} or [];
            prvs = config.naps.dependencies.ir.prevs.${insuid} or [];
            getInstance =
                uid: config.naps.envs.instances.${insuid};
        in {
            instance = getInstance insuid;
            prevs = builtins.listToAttrs (map (name: {name=name; value=getInstance name;}) prvs);
            nexts = builtins.listToAttrs (map (name: {name=name; value=getInstance name;}) nxts);
        };
in {
    imports = [./options];
    naps.dependencies.ir = lib.mkMerge (lib.mapAttrsToList generateEdges config.naps.inputs.dependencies);
    naps.dependencies.graph = lib.mapAttrs generateGraph config.naps.envs.instances; #mapped on all instances (not only the ones specified as inputs)
}


