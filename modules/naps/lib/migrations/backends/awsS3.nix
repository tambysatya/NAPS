{flakeRoot, inputs, config, lib, pkgs,...}:
let
    types = import "${flakeRoot}/lib/types" {inherit inputs lib;};
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};

    # naming standardisation:
    bucketName = instanceuid: "backups-${instanceuid}";

    
    args = types.submodule {
        options = {
            region = lib.mkOption {
                description = "In which region te bucket should be created";
                type = types.str;
                default = "garage";
            };
        };
    };
    acceptedSources = ["stdio"];
    links = 
        args: instanceuid:
        {
            s3 = [
                {bucket = bucketName instanceuid; owner="root"; reload=[];}
            ];
        };

    #AWS allows us to pass credential using env variables. 
    aws-credentials = 
        args@{region,...}: 
        instanceUID:
        let access = builtins.head (links args instanceUID).s3;
        in 
        ''
            export AWS_ACCESS_KEY_ID=${builtins.readFile "${utils.paths.git}/${utils.s3_key_id access}"}
            export AWS_SECRET_ACCESS_KEY=$(cat /var/lib/secrets/${utils.s3_key access})
            export AWS_DEFAULT_REGION="${region}"
        '';
    awscp = 
        args: instanceUID: backup_id:
        ''
            ${aws-credentials args instanceUID}
            ${lib.getExe pkgs.awscli2} s3 cp - \
                s3://${bucketName instanceUID}/${backup_id}.bak \
                --endpoint-url https://s3.${config.naps.topology.domain}
        '';
    awsrm =
        args: instanceUID: backup_id:
        ''
            ${aws-credentials args instanceUID}
            ${lib.getExe pkgs.awscli2} s3 rm \
                s3://${bucketName instanceUID}/${backup_id}.bak \
                --recursive \
                --endpoint-url https://s3.${config.naps.topology.domain}
        '';
    awsCheckExists =
        args: instanceUID: backup_id:
        ''
            ${aws-credentials args instanceUID}
            if output=$(${lib.getExe pkgs.awscli2} s3 ls \
                            s3://${bucketName instanceUID}/${backup_id}.bak \
                            --endpoint-url https://s3.${config.naps.topology.domain} 2>&1); then 
            
                if [[ -n "$output" ]]; then
                    echo "Error awsCheckExists: destination already exists: ${bucketName instanceUID}/${backup_id}" >&2
                    exit 1
                fi
            else
                echo "Error awsCheckExists: cannot check destination: $output" >&2
                exit 1
            fi
        '';
    awsmv = 
        args: instanceUID: old_backup_id: new_backup_id:
        ''
            ${awsCheckExists args instanceUID new_backup_id}
            ${lib.getExe pkgs.awscli2} s3 mv \
                s3://${bucketName instanceUID}/${old_backup_id}.bak \
                s3://${bucketName instanceUID}/${new_backup_id}.bak \
                --endpoint-url https://s3.${config.naps.topology.domain}
        '';

in {

naps.lib.migrations.backends.awsS3 = {
    documentation = "S3 backend reading stdio and outputing everything in a bucket";
    inherit args acceptedSources links; 
    write = awscp;
    read = awscp;
    clean = awsrm;
    alreadyExistsP = awsCheckExists;
    mvOrFail = awsmv;
};
    
}
