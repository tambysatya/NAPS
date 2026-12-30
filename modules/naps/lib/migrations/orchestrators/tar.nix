{flakeRoot, inputs, config, lib, pkgs,...}:
let
    types = import "${flakeRoot}/lib/types" {inherit inputs lib;};
    orchestrator_args = types.submodule {
        options = {
            directories = lib.mkOption {
                description = "direcotry name to be exported";
                type = types.listOf types.str; #TODO attrsOf instead of list ? To pass specific migration options for each database ?
                default = [];
                apply = lib.unique;
            };
        };
    };
    mkScript = 
       scriptName:
       perdirCommand:
       orchestratorArgs@{directories,...}:
       instanceUID:
       callback: # data_ref -> restore_command -> script
       pkgs.writeShellScriptBin scriptName
       ''
         ${lib.concatMapStringsSep "\n"
            (dir:
             callback dir (perdirCommand dir))
            directories}
       '';

    mkExport = 
        mkScript
            "tar-export"
            (dir: "${lib.getExe pkgs.gnutar} -czf - ${dir}");
    mkImport = 
        mkScript
            "tar-export"
            (dir: "${lib.getExe pkgs.gnutar} -xzf - -C ${dir}");

    mkClean =
        orchestratorArgs@{directories,...}:
        instanceUID:
        callback:
        pkgs.writeShellScriptBin "tar-clean"
        ''
            ${lib.concatMapStringsSep "\n"
                (dir: callback dir)
                directories}
        '';
in {
    config.naps.lib.migrations.orchestrators.tar = {
        documentation = "Orchestrator relying on tar.gz to compress / restore directories from/to standard io";
        args = orchestrator_args;
        inherit mkExport mkImport mkClean;
    };
}


