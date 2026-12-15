{flakeRoot, inputs, config, lib, pkgs,...}:
let
    types = import "${flakeRoot}/lib/types" {inherit inputs lib;};
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};

    documentation = ''
        This policy triggers a backup of the persistent data before each update, in order to be
        able to rollback without dataloss
    '';

    args = null; #TODO

in {

}


