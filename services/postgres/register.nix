{inputs, config, lib, pkgs,...}:

let

    topology = config.naps.topology;
    hostname = "postgres.${topology.domain}";
    owner = "postgres";
    reload = ["postgresql.service"];

    backupScript = 
        backup_name: # any name (e.g. the service instance)
        backup_backend@{mkSave, mkRestore, mkClean, ...}: #mkCommand: backup_name -> command
        backup_args: # a black box to transmit to each function of the backend
        let

            dbaccesses = 
                lib.concatLists 
                    (lib.mapAttrsToList (insname: {accesses,...}: builtins.attrValues accesses) 
                    config.naps.links.all.postgres.consumers);
            globalObjects = "${backup_name}-global";
            backupDBName = access@{database,...}: "${backup_name}-db-${database}";
            mkDBBackupScript = 
                access@{database,...}:
                ''
                  pg_dump -U postgres -Fc "${database}" \
                    > ${mkSave backup_args (backupDBName access)}
                '';
            mkDBRestoreScript = 
                access@{database,...}:
                ''
                    ${mkRestore backup_args (backupDBName access)} | pg_restore -U postgres -d ${database}
                '';
            backupScript = 
                ''
                    pg_dumpall -U postgres --globals-only \
                      > ${mkSave globalObjects}
                    ${lib.concatMapStringsSep "\n"
                        mkDBBackupScript
                    dbaccesses}
                '';
            restoreScript = 
                ''
                    ${mkRestore globalObjects} > psql -U postgres -d postgres
                    ${lib.concatMapStringsSep "\n"
                        mkDBRestoreScript
                    dbaccesses}
                '';
            cleanScript = 
                ''
                    ${mkClean globalObjects}
                    ${lib.concatMapStringsSep "\n"
                        (access: mkClean backup_args (backupDBName access))
                    dbaccesses}
                '';
        in {
            inherit backupScript restoreScript cleanScript;
        };
in {

naps.services.postgres = {
    path = ./.;
    provides = ["postgres"];
    configureListen = addr: {
        services.postgresql.settings.listen_addresses = lib.mkForce addr;
    };
    users.postgres = {service = "postgresql"; uid=10005;};
    assets."tls" = {
        ${hostname} = {
            generateArgs = {inherit hostname;};
            installArgs = {inherit owner;};
            inherit reload;
        };
    };
    persistent = {
        "/var/lib/postgresql" = {inherit owner reload;};
    };
};

}

