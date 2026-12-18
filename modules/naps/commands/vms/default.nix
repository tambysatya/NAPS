{flakeRoot, lib, inputs, config, pkgs, ...}:

/* Assets-related commands. */

let
    utils = import ../lib {inherit flakeRoot inputs lib config pkgs;};

    mkRebuild = 
        vmname: _:
        let
            ip = config.naps.topology.vms.${vmname}.ip;
        in pkgs.writeShellScript "rebuild-${vmname}" ''
            echo -e "${utils.yellow "Rebuilding ${utils.bold vmname}."}"
            nixos-rebuild switch --flake .#${vmname} --target-host root@${ip}
        '';

in {
    imports = [
        ./options.nix

        ./install-assets.nix
    ];
    naps.commands.subcommands.vms.rebuild = lib.mapAttrs mkRebuild config.naps.topology.vms;
}
