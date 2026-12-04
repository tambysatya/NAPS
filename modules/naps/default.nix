{flakeRoot, lib, inputs, config,...}:

let
    napstypes= import "${flakeRoot}/lib/types" {inherit inputs lib;};
    types = napstypes;

    serviceModules = map (name: "${flakeRoot}/services/${name}/register.nix") types.serviceNames;

in {
  imports = [
             ./lib # extensions: asset providers, endpoints types, ...
             ./inputs
             ./topology # Inventory of the deployement (which service on which vm on which host)
             ./services # Requirements of each available service
             ./envs # Deployement environments
             ./assets # assets management

             ./endpoints # Endpoints providers
             ./links     # Links providers

             ./persistent # data persistency

             ./dependencies # dependencies between service instances


             # Intermediate representations
             ####
            
             ./outputs];

/*  
  config.assertions = lib.mapAttrsToList
    (vmName: vm: {
      assertion = builtins.hasAttr vm.host config.naps.hosts;
      message = "Undefined ${vm.host} for ${vmName}";
    }) config.naps.vms;
*/
}
