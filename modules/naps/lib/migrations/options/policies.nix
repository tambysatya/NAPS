{flakeRoot, lib, inputs, config, ...}:


let
    types = import "${flakeRoot}/lib/types" {inherit lib inputs;};

    # PolicyArgs -> BackendArgs -> Backend -> ServiceUID -> BackupRuleName -> (data_ref -> command -> script)
    policyCommand = with types; functionTo (functionTo (functionTo (functionTo (functionTo (functionTo (functionTo str))))));
    policy = types.submodule {
        documentation = lib.mkOption {
            description = "Documentation of the orchestrator";
            type = types.str;
            default = "";
        };
        args = lib.mkOption { 
            description = "Type of orchestrator_args (passed to each exposed function)";
            type = types.nullOr types.raw;
            default = null;
        };
        mkOnImport = lib.mkOption {
            description = ''
                Generates a callback used whenever the orchestrator wants to import datas.
                Type: PolicyArgs -> BackendArgs -> Backend -> ServiceUID -> BackupRuleName
                      -> (data_ref -> import_command -> script).
                Parenthesis are explicitely added to put emphasis on the curryfication.
            '';
            type = policyCommand;
        };
        mkOnExport = lib.mkOption {
            description = ''
                Generates a callback used whenever the orchestrator wants to export datas.
                Type: PolicyArgs -> BackendArgs -> Backend -> ServiceUID -> BackupRuleName
                      -> (data_ref -> export_command -> script).
                Parenthesis are explicitely added to put emphasis on the curryfication.
            '';
            type = policyCommand;
        };
        mkOnClean = lib.mkOption {
            description = ''
                Generates a callback used whenever the orchestrator wants to export datas.
                Type: PolicyArgs -> BackendArgs -> Backend -> ServiceUID -> BackupRuleName
                      -> (data_ref -> script).
                Parenthesis are explicitely added to put emphasis on the curryfication.
            '';
            type = policyCommand;
        };
        mkNixosModule = lib.mkOption {
            description = ''
                A policy can generate a NixosModule that is appended to the configuration
                of the DeployementEnvironment. This is especially useful for policies 
                involving reccurents backups, therefore necessitating the creation of
                some systemd services.
                Type: PolicyArgs -> BackupRuleName -> NixosModule
            '';
            type = with types; functionTo (functionTo deferredModule);
            default = _: {};
        };
    };

in {
options.naps.lib.migrations.policies = lib.mkOption {
    description = ''
        Backups policies: procedure handling when the backups are triggered (e.g. rotation between backups)
        Should not be confused with "Retention Policy" which is a parameter of the backend
    '';
    type = types.attrsOf policy;
    default = {};
};

}
