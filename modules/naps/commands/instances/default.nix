{flakeRoot, lib, inputs, config, pkgs, ...}:

/* Assets-related commands. */

let
    utils = import ./lib {inherit flakeRoot inputs lib config pkgs;};


in {
    imports = [
        ./options.nix

        ./backup.nix
        ./shutdown.nix
    ];
}
