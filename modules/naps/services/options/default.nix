/* Exposed API to register modules informations */
{flakeRoot, lib,inputs, config, ...}:
let libtypes = lib.types;
    utils = import "${flakeRoot}/lib" {inherit lib inputs;};
    napstypes = import "${flakeRoot}/lib/types" {inherit lib inputs;};
    types = libtypes // napstypes;

    checkService =
        srvname: srvconf@{persistent, backups,...}:
            assert (! (persistent != {} && backups.script == null)) || builtins.trace ("Warning: ${srvname} has persistent resources but does not describe a backup method") true;
            srvconf;

in
{
   options.naps.services = lib.mkOption {
        description = "Services resources";
        type = lib.types.attrsOf types.serviceOptions;
        apply = lib.mapAttrs checkService;
   };

}
