{flakeRoot, lib, inputs,config,...}:

/* Summarize all the commands of the naps tool */

let
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};
in {
    imports = [./options];
}


