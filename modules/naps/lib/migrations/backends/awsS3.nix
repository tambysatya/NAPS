{flakeRoot, inputs, config, lib, pkgs,...}:
let
    types = import "${flakeRoot}/lib/types" {inherit inputs lib;};
    utils = import "${flakeRoot}/lib" {inherit inputs lib;};

    # naming standardisation:
    bucketName = instanceuid: "backups-${instanceuid}";

    
    args = null; #TODO can include the backup region, the retention policy,...
    acceptedSources = ["stdio"];
    links = 
        args: instanceuid:
        {
            s3 = [
                {bucket = bucketName instanceuid; owner="root"; reload=[];}
            ];
        };

    #AWS allows us to pass credential using env variables. 
    /* TODO
    aws-credentials = 
        args@{region ? "garage",...}: 
        instanceuid:
        ''
            export AWS_ACCESS_KEY_ID=${builtins.readFile "${utils.paths.git}/${utils.s3_key_id (bucketName instanceuid)}"}
            export AWS_SECRET_ACCESS_KEY=$(cat /var/lib/secrets/${utils.s3_key})
            export AWS_DEFAULT_REGION="garage"
        '';
    */
    write = 
        args: instanceUID: backup_ref:
        ''
                 aws cp - \
                s3://${bucketName instanceUID}/${backup_ref}.bak \
                --endpoint-url https://s3.${config.naps.topology.domain}
        '';
in {
    
}
