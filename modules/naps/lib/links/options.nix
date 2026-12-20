{flakeRoot, lib, inputs, config, ...}:

let
    utils = import ../lib {inherit inputs lib flakeRoot;};    
    types = import "${flakeRoot}/lib/types" {inherit lib inputs;};
    

    orchestatorConf = types.submodule {
        options = {
            orchestrator = lib.mkOption {
                description = ''
                    Name of the selected orchestrator, that will be run on the provider to extract
                    the data related to this link
                '';
                type = types.str;
            };
            mkConfig = lib.mkOption {
                description = ''
                    How to generate the specific orchestrator configuration, based on the links 
                    consumed by the client
                    type: [Access] -> OrchestratorConf
                '';
                type = types.functionTo types.anything;
            };
        };
    };

    linkProvider = types.submodule {
        options = {
            endpoints = lib.mkOption {
                description = "Which endpoints are necessarily exposed by a service providing the link: EndpointType -> [Endpoints]";
                type = types.attrsOf (types.listOf types.endpoint);
                default = {};
                apply = eps: if eps == {} then throw "Link unreachable: some endpoints must be specified" else eps;
            };
            access = lib.mkOption {
                description = "The type of the access. Is a submodule containing at least the field reload";
                type = types.access;
                default = null;
            };
            accessuid = lib.mkOption {
                description = "Construct a unique ID from the access";
                type = types.functionTo types.str;
            };
            assets = lib.mkOption {
                description = ''
                    A function that produces the set of assets consumed by the link, based on the deployement environment
                    and the link providers environments:
                    Env -> [Env] -> Access -> Map Provider (Map AssetName ShippedAsset)
                '';
                type = types.functionTo(types.functionTo (types.functionTo (types.attrsOf (types.attrsOf types.shippedAsset))));
                default = _: _: _: {};
            };
            waitLinkUp = lib.mkOption {
                description = "A script that should wait until the link is up";
                type = types.str;
            };
            storesData = lib.mkOption {
                description = ''
                    If set, this link stores some data for the consumer on the provider (e.g. 
                    for databases or s3 links). Therefore, a backup orchestrator should be
                    provided in order to generate a script that backups everything related
                    to a consumer
                '';
                type = types.nullOr orchestatorConf;
                default = null;
            };
        };
    };


    #TODO LDAP links
in {

options.naps.lib.links = lib.mkOption {
    description = "Links providers";
    type = types.attrsOf linkProvider;
    default = {};

};

}
