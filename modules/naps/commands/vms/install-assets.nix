{flakeRoot, lib, inputs, config, pkgs, ...}:

/* Assets-related commands. */

let
    utils = import ../lib {inherit flakeRoot inputs lib config pkgs;};

    mkInstallScript =
        vmname: scriptContent:
        let 
            uploadAssets = ''
                echo -e "${utils.yellow "Uploading assets on ${utils.bold vmname}."}"
                scp -r \
                    ${utils.paths.perVM}/${vmname} \
                    root@${config.naps.envs.all.${vmname}.ip}:${vmname}-assets 

            '';
            remoteScript = pkgs.writeShellScript "install-assets-${vmname}" ''
                export PREFIX=/
                export SRCPREFIX=/root/${vmname}-assets
                
                echo -e "${utils.yellow "Installing assets on ${utils.bold vmname}."}"
                ${scriptContent}

                echo -e "${utils.yellow "Cleaning the remote assets directory"}"
                rm -R "$SRCPREFIX"
            ''; #TODO also reload the services ?? but if we want not to reload ALL the services (only the one that have changed) it is a stateful operation. Maybe rebuild switch instead ? Or do it in a more global subcomand
            installAssets = 
                utils.mkSSHCommand 
                    "remote-install-assets-${vmname}.sh" 
                    {
                        env = config.naps.envs.all.${vmname};
                        port = 22;
                        script = remoteScript;
                    };
        in 
        pkgs.writeShellScript "install-${vmname}.sh"
        ''
            set -euo pipefail

            set -x
            ${uploadAssets}
            ${installAssets}
            echo -e "${utils.yellow "Assets were successfully installed on ${vmname}."}"
        '';
in 
{
    naps.commands.subcommands.vms.install-assets = lib.mapAttrs mkInstallScript config.naps.assets.outputs.scripts.install;
}
