{flakeRoot, lib, inputs,config, pkgs, ...}:

/* Summarize all the commands of the naps tool */

let
    types = lib.types // (import "${flakeRoot}/lib/types" {inherit lib inputs;});
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};
    help = ''
        cat <<-EOF
        Usage: naps <command>

        Commands:
            instances: Instance-specific commands
            vms : VM-specific commands
            infra : Global commands (genreate-assets,...)
        EOF
    '';
        /*
        default = ''
            cat <<-EOF
            Usage: naps <command>

            Commands:
                init: initializes an infrastructure using a standard template
                plan: Show infrastructure changes
                apply: Deploy infrastrucure

            It is possible to perform a specific task of the deployement using the following commands:
                check: checks if the infrastructure is coherent
                build <assets|domains|iso>: Generates the assets, terraform domains or self-install iso
                provisioner <upload|run>: Uploads the secrets on the provisioning server or starts the services
                deploy [tofu| rebuild]: Deploys the terraform or the nixos config (both if empty)
                update <vm>: build and deploy the configuration of a specific vm
            EOF
        '';
        */
in {

options.naps.commands.subcommands.help = lib.mkOption {
    description = "NAPS help";
    type = types.str;
    default = help;
};
options.naps.commands.main = lib.mkOption {
    description = "The main script.";
    type = types.path;
};

}
