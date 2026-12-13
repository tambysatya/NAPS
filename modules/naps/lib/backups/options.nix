{flakeRoot, lib, inputs, config, ...}:

let
    utils = import ../lib {inherit inputs lib flakeRoot;};    
    types = import "${flakeRoot}/lib/types" {inherit lib inputs;};
    

    backupBackend = types.submodule {
        options = {
            args = lib.mkOption { #TODO not used but may include e.g. the retention policy of this backend (only for updates, long-term, the region in case of S3 backend, ...)
                description = "Backend configuration type description. Must be passed as an argument of all the functions"; 
                type = types.nullOr types.raw;
                default = null;
            };
            links = lib.mkOption {
                description = "Requested links. Args -> backup_name -> Map Type [Access]";
                type = types.functionTo (types.functionTo (types.attrsOf (types.listOf types.access)));
            };
            mkSave = lib.mkOption {
                description = ''
                   Function providing a script to backup a stream from stdio given an arbitrary name representing the backup.  
                   type: Args -> backup_name -> Command
                   where Command is a bash script reading stdio and backupping
                '';
                type = types.functionTo (types.functionTo types.str);
            };
            mkRestore = lib.mkOption {
                description = ''
                   Function providing a script that pushes a stream in stdio containing the specified backup
                   type: Args -> backup_name -> Command
                   where Command is a bash script pushing the backup stream into stdio
                '';
                type = types.functionTo (types.functionTo types.str);
            };
            mkClean = lib.mkOption {
                description = ''
                   Function providing a script that cleans everything related to backup_name
                   type: Args -> backup_name -> Command
                '';
                type = types.functionTo (types.functionTo types.str);
            };
        };
    };


    #TODO LDAP links
in {

options.naps.lib.backups = lib.mkOption {
    description = "Backups backends";
    type = types.attrsOf backupBackend;
    default = {};

};

}
