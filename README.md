


# NAPS: Nix-based Automated Plumbing System

![With NAPS, enjoy more naps !](./images/naps.png)

*With NAPS, enjoy more naps !*

Logo art inspired from [Disko](https://github.com/nix-community/disko)

Status: WIP, experimental

Features: 

- declarative and reproducible deployement using NixOS
- automated generation of secrets (services passwords, databases access...) from the infrastructure inventory
- clear separation between systems and data: systems can be safely destroyed without risking any data loss
- automatic virtual machines generation and configuration using Open Tofu
- automatic generation of reverse-proxys with TLS enabled
- automatic generation of systemd services in order to integrate dependencies between services across the infrastructure (WIP)
- simple API to integrates more services: simply declares the passwords, ssl certificates, and endpoints: everything will be automatically generated.

see `examples/` 

## Try

```
    nix flake new -t github:tambysatya/NAPS my-infra/
```

If you use a SSH provisioner, a ssh session must be running during the deployement (otherwise the service is stopped by systemd) TODO

## Compilation:

Each service declares the resources it needs (secrets, endpoints, postgres bases...). The compilation is split into two phases.

- During the first phase, the compiler summarizes the resources requirements of each services over the infrastructure
- During the second phase, the resources are allocated, e.g. reverse proxys / pNAT rules are built (depending on the type of endpoint), users and secrets are created (if the services is runned inside a container)...
- 
## Warning:

Some passwords (e.g. the keycloak initial password) are necessarily world readable. This means that the password will live in `/nix/store`. Moreover, if the flake is evaluated purely, the password must be part of the git (this is why `gen-secrets` puts it in .secrets/git). Therefore, some passwords **must** be changed (i) fast (ii) before any commit. 

## Code Architecture:

Main module: config.infra

- infra.topology : description of the infrastructure (filled during the deployement)
- infra.services.name : API for services to register what are their needs
- ... others are internal structures which are essentially views of the infrastructure to simplify secret generation, visualization, coherence verification...

## Config

- naps.assets: declaration of new asset: generation/installation 
- naps.endpoints: declaration of new endpoints types: contains proxy/firewall configuration  + asset declarations
- naps.links: declaration of new link type: contains services dependencies + asset declaration + endpoints 
- naps.persistent: declaration of new type of persistent data + backup/migration procedures

## IRs:

### naps.internal.links
    - all: providers and requesters of each link type
    - perEnv / perVM: aggregation of each requester
### naps.internal.endpoints
    Describes which endpoints are reached / exposed by each environment/VM.
    Note: 
    - `naps.internal.endpoints.perVM.details` describes the endpoints of each VM grouped by containers while `naps.internal.endpoints.perVM.global` flattens this list
    - endpoints that are simultaneously exposed and reached are removed from the reached list. It is assumed that if an endpoint is exposed, you can access it locally. In addition, this is true at the level of the VM, which means that if a container exposes an endpoints => a proxy will be created on the vm => the endpoint is reachable by everyone, no matter how.

    This second assumption is maybe too large. If an endpoint is reached only by the containers of the VM, there is no need to open it publicly. TODO

# TODO

- step-renew: use a service user instead of root

- network config in infra + regroup the options by theme 

- persistence of datas: Two independent tofu states: compute state (destroyable) and storage state (persistent)


- TODO tests (config works + secrets exists + secrets are properly encrypted + no clash between users)


- hydra: use S3 cache ?

- users: some usersID are set by their own service. Now we FORCE it to a new value (our) but not sure if this is a good approach TODO

- Services: maybe services/default.nix should contain the registration and servicse/config.nix the content ?? 

- GARAGE: adjust the snapshot interval

- LDAP: use a more structured  access definition in links (currently its just a filename which is less structured than dbAccess@{database,...} or s3access@{bucket,...})
 
 - TODO: write a help website, describing the step to check if there is a problem: 1/ logs of the app/system, 2/ logs of haproxy 3/ check if the links have been properly deployed 4/ check if the secrets have been deployed everywhere. The command naps debug can do these steps




Deployement:
- curent refactor involved deployement options (like priority), but VMs may also have tags (like testing, backup) that is applied to their services


Migration:
- store the current state in a JSON
- add an ID to each service of the infra
- generate unique IDs from persistent resources from the ID of the service requiring it
- generate a migration script from the current state and the desired state


- Assume that there is only one shared volume per VM: therefore there is no need to declare it in the inventory, except maybe to change the default size

- TODO: stores the TLS certificates rootca + interùmediate ca in the nix store to ensure a pure reproducible behavior
- EXTEND: put the secrets in the store of the provisioning machine ?

- TODO:  the iso should use the network config of the vm it tries to install (to avoid requiring a dhcp)
 
### Refactor

- modules should be self-contained:
    + The inputs of the module is standardized
    + The modules builds the IR based on its inputs
    + Other Modules interacting with this module just add stuff to the input
    + To avoid infinite recursion, modules should have: name.inputs name.ir  and name.outputs ?

- naps.secrets:  
    + implements constructors to create serets declaration (mkS3Secrets, mkDBSecrets...)
    + TODO enable logging
    + TODO; logging should be a service added manually: it can then declare its own secrets (mtls for instance)
    + TODO: check if each asset providers is declared + types of inputs + each secret has at least one reload
    + Create a service that checks periodically if all the secrets are there, and if its not the case, pull from the provisioning server using mTLS. This service should be a requierment of all the services requestings secrets => we need a reload entry for each secret
    + INPLACE deploy: the identity certificate should be prefixed with "vm-" to avoid conflicts if the vm is named after a service (e.g. your vm is named hydra like the service)

    + install scripts: need to handle the situation where a secret is already isntalled (e.g. removing the directory if it exists) => use an env variable like PATH_PREFIX=/mnt or PATH_PREFIX="" ?
    + PRIO: naps.assets.default: clean the code of the link processing, because the secrets passed to the hosts + secrets passed to the target may differ. Note that e.g. pgpass may be enabled for the target but not for the hosts;

    +TODO: assets scripts should be based on config.naps.services instead of config.naps.assets

    + TODO: index by provider (like for the endpoints) instead of having an heterogeneous list of assets.
    + TODO: in .secrets/plain: generate separates dir per providers (allowing to have the same asset name if produced by two providers ?)

    + TODO: container secrets should be stored in /var/lib/secrets/<containername>
    + in addition: container secrets should be installed in this directory, e.g. in /var/lib/secrets/<containername>/var/lib/secrets ...
    + then, these secrets can be simply bind-mounted

- naps.endpoints:
    + should generate the proxy of each vm (the minimum number of endpoints required to be connected) based on the links
    + thus it would not be required to update all the infra when a new endpoints appears / disappears.
    + services providing a link should not specify the corresponding endpoints: these endpoints should be automatically added.
    + same as assets: assets associated to a link should be automatically added
    + Two services instances having the same priority should be load balanced
    + Maybe refactor the DSL and use outputs.config instead of having generateProxy, generateFirewall,...

- NAPS application: 
    + allows either to deploy a VM or to "update" a VM (without tofu) - using rebuils / ssh for the secrets
    + tofu --auto-aprove (bad practice ?)
    + the provisioner ports cannot be parametrized since the secret provisioner derivation is pulled from the public github. SOlution => should pass the ports as an argument
    + should perform lazy rebuilds whose configuration (or secrets have changed)

- naps.lib: an interface to register actions that can do naps (based on keys)
    + should contains assets providers (instead of naps.assets.providers)
    + should contain all "links providers" (need a formalism to declare new links, the same way we can declare new assets)
- naps.global (or naps.override): all global configuration and/or modifications of the standard config by the user
    + should contain the list of defaults services
    + should contain overrides of the default service configuration
    + naps.global.adopt should contain the list of existing links/services available in the infra
- move the intermediate representations into naps.internal:
    + user API is still exposed under naps. (i.e. naps.topology, naps.services, naps.global)
    + internal represnetation are built e.g.:
        - naps.internal.services (essentially naps.services decorated with some metadatas like the deployement)
        - naps.inernal.assets: as designed previously
        - naps.internal.volumes: should be refactored to allow easier migrations
        - naps.internal.links: should be refactored the same way as naps.assets: with a proper API to declare new links. Will be helpful, bc step-renew and journald are essentially links too
        - naps.internal.endpoints: should be refactored to generate a complete map and allow easy network piping
        - naps.internal.deploy (useful ??)
   + naps.outputs.{systems, domains}: contains the (terranix)configurations

- having an API to declare "default services": => should amount to add a deployement environment for each vm that does not disable it explicitely


### Notes

- ssh assets => public key of github added in the known_host. The list of hosts should be registered by the service.

### Late game project

- write a tool that deploys only the vm that have changed
- maybe deploy a static provisioning server to give new secrets or change secrets dynamically to the vm. EG a new vm is created, requesting postgres, it could be great that postgres have a daemon listenning to the provisioning server, and updates its database (creates new key) dynamically without having to redeploy it
- ip_nonlocal_bind on vm hosting containers to allow haproxy listen to the veth interfaces of the containers before actually running the containers => maybe find a proper solution ? 


### Prio

- naps.services.<name>.deployement should be in naps.deploy.services.<name> instead

- Use UserID instead of proper user creation (for the secrets and files within the containers)
- containerMount non-shared persistent volumes
- config: use deploy.<name>.reverseProxy and deploy.<name>.proxy to handle clearly both directions of the proxy and resolves conflicts ?
- instead of working in domain (local.fr) create a subdomain like (naps.local.fr) to ensure no clash with existing installation
- params the ip address of the containers private network (currently forced to be 192.168.100.0/24) 
- integrate full chain in the certificates and only pass root_ca.crt (not intermediate_ca.crt) (WIP)
- deploy: being able to deploy new machines withotu destroying the others 
- containers: BRIDGE all the interfaces for the vm to allow haproxy to listen simultaneously for all containers ?TODO
- containers: BLOCK routing between two containers (is it possible ? probably in netfilter)
- LISTENING: servers should listen on 127.0.0.1 if they are running natively; but on 0.0.0.0 if they are run within a container
- FIREWALL: ports should be oppened only if the service runs within a container (and firewall should be handled by the service)
- iso: use different iso names (otherwise tofu does not upload it)
- step: use a single-use token instead of a certificate ?
- include the secret provisioner in NAPS
- lifecycle: tofu must ignore the smbios parameters
- nix: run garbage collector every xxx days to save space ?

- ISO: should be generic (no need to rebuild it for every configuration change). The iso just download a tarball from the provisioning server, including the flake

- STEP: should run under a specific user. Problem; postgres does not accept not being owner of its TLS certificates so a mecanism should be writen
- rewrite the installer library because sometimes it appends /mnt, sometimes not, ... + should handle the in-place deployement (e.g. in this case, this should not append /mnt)

- confusion between service UUID, deployement environemnet ID (which can involves VM that runs only containers) => vm running only containers does not appear in naps.envs.
- one implication of this confusion is that we have priority over VMs (deployement environment) instead of service instances.

- VERIFY if the cehck services restarts when the secrets change (e.g. by adding an endpoint or a dbaccess somewhere)

-TLS: increase the lifetime of the certificates to 7d (in case of power cuts...)
- In health-checks: haproxy does NOT check the ssl certificate. Is it a problem ? THe TLS is checked between the frontend HTTP-passtrhough and the frontend HTTP-termination (both on the same HAProxy isntance...) TODO
- issue: multiple services exposing the same endpoint will share the same tls certificate (which may cause an issue for refreshing)
    => asset managment should pass an option "shared" or "unique" ? TODO

- we rely on ANYCORN which is not packaged by nixos so we have to maintain it ouerselve

-provisionign should shutdown itself after a certain moment + tokens should be erased after a certain deadline
- /!\ the provisioning service relies on DNS: need to generate a haproxy entry => MANDATORY
- the provisioning services should follow the standard declaration (endpoints, secrets,...)
- disable healthcheck on the haproxy backend pointing to the provisioning


- add an interface to define "constant services" services that are deployed by default. Now its handled manually.
    => Default services should be declared in the infrastructure description: not by themselves (service description just declares the behavior)
    => The infrastructure description can import a sef of "default config" that can be override (via the usual options mechanism)
    => This way, services just declare what they do, but not HOW to use them
    Ideas of "constant services"
    - journald-remote (logging service)
    - step-renew (handled differently now)
    - assets-* (services fetchings the assets at each rebuild)
    - step-ca for ssh keys could be a great addition
   The services will then have a register.nix and a configuraiton as a function taking {config, deploy, ...} in argument
- see if instead of passing every attribute of naps, we can pass naps // {outputs={}} to avoid having an infinite recursion.


### IDEAS

- add a "why" option in the persistent directory declaration in register to add a message describing why the repository is useful whenever the user does not declare it. E.G "/nix: used for hydra to cache builds. Should be consequent enough to handle multiple versions of the same project"

- add a naps.predicate that summarizes characteristics of the network like have_ca, have_hydra, have_postgres,...

BACKUPS:
- display which backups policy are NOT implemented (e.g. longterm-remote) ?


CHECKS:
- check that each disk is declared once
- each disk is mounted on ONE mountpoint
- each mountpoint is declared by one disk
- Two services does not request the same repository
- checks if the partitions exist on the KVM hosts 
- centralizeLogs cannot be enabled if journald-remote is not deployed
- Two services are not listening simultaneously on the same port (at least on the same system)
- Assets: TLS certificates must have a reload part
- Assets: each asset type should have a provider
- check if there is no clash in the endpoints ports/hostnames (across all the registered services)
- configureListen must be defined if an endpoint is exposed
- CHECK naps.inputs


SERVICES:
-disabled forgejo-dump. Is it useful ??

PROBLEMS:
- evaluation warning: autoinstall.service is ordered after 'network-online.target' but doesn't depend on it

SECURITY:
- allow only specific IPs on endpoints providing links (in order to increase the security ?) - drawback: on rebuilds, all the endpoints might be rebuilt since their firewall may change
- Checks of non-emptyness of the reload list of link accesses have been disabled (because backup scripts may request links, but are not necessarily bound to a systemd service). See lib/types/links.nix. It could be great to re-enable this check

EXPERIMENTS:
- check multiple containers running on the same VM
- check if instead of having the specified domain we works with "naps.domain". Should work out of the boxe. Should also with test.domain (=> would allow to do loadbalancing during testing)


TODO:
- choose a strategy to outputs multiple config because .mergeAll vs lib.mkMerge leads to errors (!!!)
- serviceInstance => replace serviceIdentity in naps.topology (the deployement field is set to null by default)
- bind to a CVE API to identify flaws on the deployed packets
- step-renew: step-renew should list all the certificates availables on the machine and refresh them, instead of being configured from naps.inputs.assets. This would allow users to use a different method to refresh the certificates instead of necessarily rely on step-renew

- declarative way to declare keycloak realms ?
- use terranix to create lvm partitions

- FIX hydra udpate (26.11 introduced new granularity in config files)
