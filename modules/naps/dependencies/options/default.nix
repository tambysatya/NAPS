{flakeRoot, lib, inputs,config,...}:

/* Integrates dependencies between services */

let
    types = lib.types // (import "${flakeRoot}/lib/types" {inherit lib inputs;});
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};

    node = types.submodule {
        options = {
            instance = lib.mkOption {
                description = "Instance of the current service node";
                type = types.serviceInstance;
            };
            prevs = lib.mkOption {
                description = ''
                    The list of service instances this service depends
                    Map ServiceID ServiceInstance
                '';
                type = types.attrsOf types.serviceInstance;
                default = {};
            };
            nexts = lib.mkOption {
                description = ''
                    The list of service instances depending from this service 
                    Map ServiceID ServiceInstance
                '';
                type = types.attrsOf types.serviceInstance;
                default = {};
            };
        };
    };

    scripts = types.submodule {
        options = {
            shutdown = lib.mkOption {
                description = "Shutdowns all the services and their dependencies";
                type = types.str;
                default = "";
            };
        };
    };

in {
    options.naps.dependencies.ir.nexts = lib.mkOption {
        description = "Nodes following the current node";
        type = types.attrsOf (types.listOf types.str);
        default = {};
        apply = lib.mapAttrs (_: lib.unique);
    };
    options.naps.dependencies.ir.prevs= lib.mkOption {
        description = "Nodes preceding the current node";
        type = types.attrsOf (types.listOf types.str);
        default = {};
        apply = lib.mapAttrs (_: lib.unique);
    };
    options.naps.dependencies.graph = lib.mkOption {
        description = "Complete dependency graph between service instances";
        type = types.attrsOf node;
        default = {};
    };
    options.naps.dependencies.sources = lib.mkOption {
        description = "Source nodes: i.e nodes having no dependencies";
        readOnly = true;
        type = types.attrsOf node;
        default = lib.filterAttrs (insuid: _: node.prevs == {}) config.naps.envs.instances; # TODO the node is not created if it does not have any precedences ?
    };
    options.naps.dependencies.sinks= lib.mkOption {
        description = "Sinks nodes: i.e nodes required by no other services";
        readOnly = true;
        type = types.attrsOf node;
        default = lib.filterAttrs (insuid: node: node.nexts == {}) config.naps.dependencies.graph;
    };


}
