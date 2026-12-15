{lib, inputs, config, ...}:

let

in {
    imports = [
        ./assets.nix
        ./endpoints.nix
        ./links.nix

        ./dependencies.nix
        ./migrations.nix
    ];
}
