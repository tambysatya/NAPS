{flakeRoot, lib, inputs, config, pkgs, ...}:

/* Summarize all the commands of the naps tool */

let
    utils = import ./lib {inherit flakeRoot inputs lib config pkgs;};
in {
    imports = [
        ./options

        ./assets.nix
    ];
}


