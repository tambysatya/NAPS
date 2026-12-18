{lib, inputs, config, ...}:

let

in {
    imports = [
        ./packages.nix

        ./assets.nix
        ./endpoints.nix
        ./links.nix

        ./dependencies.nix
        ./migrations.nix
    ];
}
