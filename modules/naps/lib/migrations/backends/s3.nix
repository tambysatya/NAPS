{flakeRoot, inputs, config, lib, pkgs,...}:
let
    types = import "${flakeRoot}/lib/types" {inherit inputs lib;};
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};

    # naming standardisation:
    bucketName = instanceUID: ruleName: "backups-${instanceUID}-${ruleName}";
    mkAccess = instanceUID: ruleName: {bucket = bucketName instanceUID ruleName; owner="root"; reload = [];}; #TODO empty reload

    
    header = 
        instanceUID: ruleName:
        let access = mkAccess instanceUID ruleName;
        in ''
              export RCLONE_CONFIG_GARAGE_TYPE=s3
              export RCLONE_CONFIG_GARAGE_PROVIDER=Other
              export RCLONE_CONFIG_GARAGE_ENDPOINT="s3.${config.naps.topology.domain}"
              export RCLONE_CONFIG_GARAGE_ACCESS_KEY_ID="${builtins.readFile "${utils.paths.git}/${utils.s3_key_id access}"}"
              export RCLONE_CONFIG_GARAGE_SECRET_ACCESS_KEY=$(cat /var/lib/secrets/${utils.s3_key access})
              export RCLONE_CONFIG_GARAGE_REGION=garage
              export RCLONE_CONFIG_GARAGE_ENV_AUTH=false
        '';

    retentionPolicy = types.submodule {
        options = {
            keep = lib.mkOption {
                description = "How many backups to be kept";
                type = types.int;
                default = 1;
            };
        };
    };
    args = types.submodule {
        options = {
            region = lib.mkOption {
                description = "In which region the bucket should be created";
                type = types.str;
                default = "garage";
            };
            retention = lib.mkOption {
                description = "The retention policy";
                type = retentionPolicy;
            };
        };
    };
    links = args@{region,...}: instanceUID: ruleName: {s3 = [(mkAccess instanceUID ruleName)];};


    read = 
        args: instanceUID: ruleName: relative_filepath:
        pkgs.writeShellScriptBin "s3-read" 
            ''
                ${header instanceUID ruleName}
                ${lib.getExe pkgs.rclone} cat "garage:${bucketName instanceUID ruleName}/${relative_filepath}"
            '';

    write = 
        args: instanceUID: ruleName: relative_filepath:
        pkgs.writeShellScriptBin "s3-write" 
            ''
                ${header instanceUID ruleName}
                ${lib.getExe pkgs.rclone} rcat "garage:${bucketName instanceUID ruleName}/${relative_filepath}"
            '';
    keepLast = 
    n: instanceUID: ruleName: relative_filepath: #TODO check
        pkgs.writeShellScriptBin "s3-keep-last" 
        ''
            set -euo pipefail

            ${header instanceUID ruleName}

            ${lib.getExe pkgs.rclone} lsf \
              "garage:${bucketName instanceUID ruleName}/" \
              --files-only \
              --format "tp" \
            | sort -t';' -k1,1r \
            | tail -n "+$(( ${builtins.toString n} + 1 ))" \
            | cut -d';' -f2 \
            | while IFS= read -r file; do
                ${lib.getExe pkgs.rclone} deletefile \
                  "garage:${bucketName instanceUID ruleName}/$file"
              done
          '';
    ls = 
        args: instanceUID: ruleName: directory:
        pkgs.writeShellScriptBin "s3-ls"
            ''
                ${lib.getExe pkgs.rclone} lsf garage:${bucketName instanceUID ruleName}/${directory}
            '';
    rm = 
        args: instanceUID: ruleName: relative_filepath:
        pkgs.writeShellScriptBin "s3-check" 
            ''
                ${header instanceUID ruleName}
                ${lib.getExe pkgs.rclone} deletefile "garage:${bucketName instanceUID ruleName}/${relative_filepath}"
            '';


    checkNotExistsP = 
        args: instanceUID: ruleName: relative_filepath:
        pkgs.writeShellScriptBin "s3-check" 
            ''
            ${header instanceUID ruleName}
            if error=$(
                ${lib.getExe pkgs.awscli2} s3api head-object \
                    --bucket "${bucketName instanceUID ruleName}" \
                    --key "${relative_filepath}" \
                    --endpoint-url "https://s3.${config.naps.topology.doman}" \
                    --region garage \
                    --cli-error-format json \
                    >/dev/null 2>&1
            ); then
                echo "Backup exists"
            else
                code=$(${lib.getExe pkgs.jq} -r '.Code // empty' <<< "$error")

                case "$code" in
                    404|NoSuchKey)
                        echo "Backup absent"
                        ;;
                    *)
                        echo "Unable to check backup: $error" >&2
                        exit 1
                        ;;
                esac
            fi
            '';
    applyRetentionPolicy = 
        args: instanceUID: ruleName: backupRef:
        pkgs.writeShellScriptBin "s3-apply-retention"
        ''
            echo "Warning: applyRetentionPolicy: not implemented
        '';
in {
naps.lib.migrations.backends.s3 = {
    documentation = "Store the persistent files in a s3 bucket";
    inherit args read write ls links applyRetentionPolicy checkNotExistsP;
};
}



