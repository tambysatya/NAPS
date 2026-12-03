{inputs, config, lib, pkgs,...}:

let

    topology = config.naps.topology;
    hostname = "postgres.${topology.domain}";
    owner = "postgres";
    reload = ["postgresql.service"];

    backupScript = ''
        BACKUP_DIR="./backups/$(date +%Y%m%d)"
        mkdir -p "$BACKUP_DIR"

        # Sauvegarde des rôles et objets globaux
        pg_dumpall -U postgres --globals-only \
          > "$BACKUP_DIR/globals.sql"

        # Liste des bases utilisateur
        databases=$(psql -U postgres -Atc \
          "SELECT datname FROM pg_database WHERE datistemplate = false")

        # Sauvegarde de chaque base
        for db in $databases; do
          pg_dump -U postgres -Fc "$db" \
            -f "$BACKUP_DIR/$db.dump"
        done
    '';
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

