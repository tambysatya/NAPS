{flakeRoot, inputs, config, lib, pkgs,...}:
let
    types = import "${flakeRoot}/lib/types" {inherit inputs lib;};
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};


    documentation = ''
        This policy triggers a backup of the persistent data before each update, in order to be
        able to rollback without dataloss
    '';
    
    backupName = instanceUID: ruleName: data_ref: builtins.hashString "sha256" "${instanceUID}:${ruleName}:${data_ref}";

    args = null; #TODO
    mkOnImport =
        policyArgs:
        backendArgs:
        backend:
        instanceUID:
        ruleName:
        data_ref: import_cmd: #data_ref is the internal name of the data within the service
        let name = backupName instanceUID ruleName data_ref;
            read = backend.read backendArgs name;
        in ''
           ${read} | ${import_cmd}
        '';
    mkOnExport = 
        policyArgs:
        backendArgs:
        backend:
        instanceUID:
        ruleName:
        data_ref: import_cmd: #data_ref is the internal name of the data within the service
        ''
        
        '';
    mkOnClean =
        policyArgs:
        backendArgs:
        backend:
        instanceUID:
        ruleName:
        data_ref: import_cmd: #data_ref is the internal name of the data within the service
        ''

        '';

in {

}


