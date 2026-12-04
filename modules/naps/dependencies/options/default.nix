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
            dependsOn = lib.mkOption {
                description = ''
                    The list of service instances this service depends
                    Map ServiceID ServiceInstance
                '';
                type = types.attrsOf types.serviceInstance;
                default = {};
            };
            requiredBy = lib.mkOption {
                description = ''
                    The list of service instances depending from this service 
                    Map ServiceID ServiceInstance
                '';
                type = types.attrsOf types.serviceInstance;
                default = {};
            };
        };
    };

in {
    options.naps.dependencies.graph = lib.mkOption {
        description = "Complete dependency graph between service instances";
        type = types.attrsOf node;
        default = {};
    };
    options.naps.dependencies.sources = lib.mkOption {
        description = "Source nodes: i.e nodes having no dependencies";
        readOnly = true;
        type = types.attrsOf node;
        default = lib.filterAttrs (insuid: node: node.dependsOn == {}) config.naps.dependencies.graph;
    };
    options.naps.dependencies.sinks= lib.mkOption {
        description = "Sinks nodes: i.e nodes required by no other services";
        readOnly = true;
        type = types.attrsOf node;
        default = lib.filterAttrs (insuid: node: node.requiredBy == {}) config.naps.dependencies.graph;
    };

}
