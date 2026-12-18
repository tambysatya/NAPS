{flakeRoot, lib, inputs, config, pkgs, ...}:

/* Summarize all the commands of the naps tool */

let
    utils = import ./lib {inherit flakeRoot inputs lib config pkgs;};


    # We have an attrset of subcommands
    processAttrs =
        attrs:
        let
            generateEntry =
                key: attrsOrPath:
                ''
                    ${key})
                        shift
                        ${generateSubcommand attrsOrPath}
                        ;;
                '';
        in 
        ''
        case "''${1:-}" in
            ${lib.concatStringsSep "\n" (lib.mapAttrsToList generateEntry attrs)}

            *)
                ${if builtins.hasAttr "help" attrs then attrs.help else
                ''
                if [[ -z "''${1:-}" ]]; then
                    echo "Missing argument in $ARGS"
                    echo "Possible arguments are ${lib.toString (builtins.attrNames attrs)}"
                else
                    echo "Unknown subcommand $1"
                    echo "Possible subcommands are ${lib.toString (builtins.attrNames attrs)}"
                fi
                ''}
                ;;
        esac
        '';
    generateSubcommand = 
        attrsOrPath:
        if builtins.isAttrs attrsOrPath && ! lib.isDerivation attrsOrPath
            then processAttrs attrsOrPath
        else attrsOrPath;



in {
    imports = [
        ./options

        ./infrastructure
        ./vms
        ./instances
    ];
    config.naps.commands.main = 
        pkgs.writeShellScript 
            "naps" 
            ''
                ARGS="$1"
                ${generateSubcommand config.naps.commands.subcommands}
            '';
}


