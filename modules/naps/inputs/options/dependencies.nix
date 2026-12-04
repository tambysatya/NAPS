{flakeRoot, lib, inputs,config,...}:

/* Integrates dependencies between services */

let
    types = lib.types // (import "${flakeRoot}/lib/types" {inherit lib inputs;});
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};

    dependencies = types.submodule {
        options = {
            dependsOn = lib.mkOption {
                description = ''
                    The list of service instances this service depends
                    [ServiceID]
                '';
                type = types.listOf types.str;
                default = [];
                apply = lib.unique;
            };
            requiredBy = lib.mkOption {
                description = ''
                    The list of service instances depending from this service 
                    [ServiceID]
                '';
                type = types.listOf types.str;
                default = [];        
                apply = lib.unique;
            };
        };
    };

in
{
    options.naps.inputs.dependencies = lib.mkOption {
        description = ''
            Dependencies of each service instance. Note that the dependencies does not need
            to be exhaustive and will be completed internally. This means that if A depends
            on B, the dependency "B is required by A" will be added in the intermediate 
            representation
            Map ServiceID {dependsOn, requiredBy}
        '';
        type = types.attrsOf dependencies;
    };
}


