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
                    conf = lib.mkOption {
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
            policy = 
                mkFunction "policy"
                    ''
                        The policy of a backup describes in which scenarii the pipeline is triggered and 
                        a generic strategy of data retention. For instance, the "snapshot-on-update" is
                        only triggered before an update in order to be able to rollback the data in case
                        of failure. If the update is successful, the snapshot is destroyed. In the other
                        hand, a longterm update preserves (potentially multiple) snapshots taken at 
                        different instants, and rotates them in order to provide longterm robustness.
                        Therefore, "on-update" snapshosts may require fast disks but a small allocation 
                        while "long-term" snapshots can rely on very slow disks (e.g. LTOs) but require
                        a large capacity.
                    '';
        };
    };

in {
options.naps.inputs.migrations = lib.mkOption {
    description = ''
        Generic scripts for data migrations and backups
        type : Map InstanceUID (Map BackupRuleName Pipeline)
    '';
    type = types.attrsOf (types.attrsOf pipeline);
    default = {};
};
}


