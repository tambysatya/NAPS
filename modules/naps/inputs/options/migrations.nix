{flakeRoot, lib, inputs,config,...}:

/* Implements data migrations scripts */

let
    types = lib.types // (import "${flakeRoot}/lib/types" {inherit lib inputs;});
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};


    mkFunction = 
        name:
        description:
        lib.mkOption {
            inherit description;
            type = types.submodule {
                options = {
                    name = lib.mkOption {
                        description = "Selected ${name} name";
                        type = types.str;
                    };
                    config = lib.mkOption {
                        description = "Selected ${name} configuration";
                        type = types.anything;
                    };
                };
            };
        };

    backend = types.submodule {
        options = {
            backend = lib.mkOption {
                description = "Selected backend name";
                type = types.str;
            };
            config = lib.mkOption {
                description = "Selected backend configuration";
                type = types.anything;
            };
        };
    };
    pipeline = types.submodule {
        options = {
            orchestrator = 
                mkFunction "orchestrator" 
                    ''
                        The orchestrator is chosen by the service and knows the logics of the permanent datas.
                        Thus, it calls (possibly multiple times) the backends functions accordingly.
                    '';
            rules = lib.mkOption {
                description = 
                    ''
                        The backend is chosen during the deployement of the service. It provides several
                        functions to store the data provided by different standardized sources.
                        However, it does not depend of as specific service.

                        type: Map RuleName Backend
                    '';
                type = types.attrsOf backend;
            };
        };
    };

    checkOrchestrator =
        instanceUID: orchestrator@{name, ...}:
        let orchestrators = config.naps.lib.migrations.orchestrators;
        in assert (builtins.hasAttr name orchestrators) || throw "Unknown orchestrator for ${instanceUID}: ${name}";
           {
            inherit name;
            config = utils.checkType "module/naps/inputs/options/migrations.nix" orchestrators.${name}.args orchestrator.config;
        };
    checkBackend =
        instanceUID: ruleName: rule@{backend, ...}:
        let backends = config.naps.lib.migrations.backends;
        in assert (builtins.hasAttr backend backends) || throw "Unknown backend for backup rule ${ruleName} of ${instanceUID}: ${backend}";
        {
            inherit backend; 
            config = utils.checkType "module/naps/inputs/options/migrations.nix" backends.${backend}.args rule.config;
        };

    checkPipeline = 
        instanceUID: {orchestrator,rules}:
            let orchestrator' = checkOrchestrator instanceUID orchestrator;
                rules' = lib.mapAttrs (checkBackend instanceUID) rules;
            in {orchestrator = orchestrator'; rules = rules';} ;



in {
options.naps.inputs.migrations = lib.mkOption {
    description = ''
        Generic scripts for data migrations and backups
        type : Map InstanceUID Pipeline where PipeLine = {orchestrator, Map RuleName Backend}
    '';
    type = types.attrsOf pipeline;
    default = {};
    apply = 
        lib.mapAttrs checkPipeline;
};
}


