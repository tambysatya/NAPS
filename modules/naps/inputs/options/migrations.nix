{flakeRoot, lib, inputs,config,...}:

/* Implements data migrations scripts */

let
    types = lib.types // (import "${flakeRoot}/lib/types" {inherit lib inputs;});
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};


    backup-policies = ["snapshot-on-update" "longterm-local" "longterm-remote"];

    longtermArgs = types.submodule { #TODO not implemented
        options = {
            periods = lib.mkOption {
                description = "List of timestamps of the rotation.";
                type = types.listOf types.str;
                example =  ["1d" "5d" "10d"];
                default = [];
            };
        };
    };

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

    pipeline = types.submodule {
        options = {
            orchestrator = 
                mkFunction "orchestrator" 
                    ''
                        The orchestrator is chosen by the service and knows the logics of the permanent datas.
                        Thus, it calls (possibly multiple times) the backends functions accordingly.
                    '';
            backend =
                mkFunction "backend"
                    ''
                        The backend is chosen during the deployement of the service. It provides several
                        functions to store the data provided by different standardized sources.
                        However, it does not depend of as specific service.
                    '';
        };
    };

    checkOrchestrator =
        instanceUID: ruleName: orchestrator@{name, ...}:
        let orchestrators = config.naps.lib.migrations.orchestrators;
        in assert (builtins.hasAttr name orchestrators) || throw "Unknown orchestrator for backup rule ${ruleName} of ${instanceUID}: ${name}";
           utils.checkType "module/naps/inputs/options/migrations.nix" orchestrators.${name}.args orchestrator.config;
    checkBackend =
        instanceUID: ruleName: backend@{name, ...}:
        let backends = config.naps.lib.migrations.backends;
        in assert (builtins.hasAttr name backends) || throw "Unknown backend for backup rule ${ruleName} of ${instanceUID}: ${name}";
           utils.checkType "module/naps/inputs/options/migrations.nix" backends.${name}.args backend.config;



in {
options.naps.inputs.migrations = lib.mkOption {
    description = ''
        Generic scripts for data migrations and backups
        type : Map InstanceUID (Map BackupRuleName Pipeline)
    '';
    type = types.attrsOf (types.attrsOf pipeline);
    default = {};
    apply = 
        lib.mapAttrs 
            (instanceUID: 
             lib.mapAttrs 
                (ruleName: pipeline@{orchestrator, backend}:
                {
                    orchestrator = checkOrchestrator instanceUID ruleName orchestrator;
                    backend = checkBackend instanceUID ruleName backend;
                }));
};
}


