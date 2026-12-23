{ lib, config, ... }:
let
  cfg = config.modules.services.monica;
  dbName = "monica";
  dbUser = "monica";
  pgPort = 5432;
in
lib.my.mkModule { inherit config; } "services.oci-monica" "Monica personal CRM" {
  extraOptions = {
    version = lib.mkOption {
      type = lib.types.str;
      default = "6.0.0-preview.2";
      description = ''
        Monica release tag to run. Newest tag at time of writing; it is a
        pre-release. Check https://github.com/monicahq/monica/releases for
        newer tags or a stable line, and take a backup before upgrading.
      '';
    };

    image = lib.mkOption {
      type = lib.types.str;
      default = "ghcr.io/monicahq/monica";
      description = ''
        Container image repository. VERIFY the path with
        `skopeo inspect docker://<image>:<version>` before deploying.
      '';
    };

    hostname = lib.mkOption {
      type = lib.types.str;
      default = "monica.lan";
      description = "Name users reach Monica under. Used for APP_URL.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = lib.my.ports.monica;
      description = "Host port that the LAN reverse proxy (queen) connects to.";
    };

    containerPort = lib.mkOption {
      type = lib.types.port;
      default = 80;
      description = "Port the image listens on inside the container. VERIFY.";
    };

    dataDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/monica";
      description = "Host directory for uploaded files and other persistent state.";
    };

    envFile = lib.mkOption {
      type = lib.types.path;
      description = "Environment file (agenix) containing APP_KEY and DB_PASSWORD.";
    };
  };

  virtualisation.podman.enable = true;
  virtualisation.oci-containers.backend = "podman";

  virtualisation.oci-containers.containers.monica = {
    image = "${cfg.image}:${cfg.version}";
    ports = [ "${toString cfg.port}:${toString cfg.containerPort}" ];
    environmentFiles = [ cfg.envFile ];
    environment = {
      APP_ENV = "production";
      APP_DEBUG = "false";
      APP_URL = "http://${cfg.hostname}";

      DB_CONNECTION = "pgsql";
      DB_HOST = "host.containers.internal";
      DB_PORT = toString pgPort;
      DB_DATABASE = dbName;
      DB_USERNAME = dbUser;
    };
    volumes = [ "${cfg.dataDir}/storage:/var/www/html/storage" ];
  };

  systemd.tmpfiles.rules = [
    "d ${cfg.dataDir} 0750 root root -"
    "d ${cfg.dataDir}/storage 0750 root root -"
  ];

  services.postgresql = {
    enable = true;
    ensureDatabases = [ dbName ];
    ensureUsers = [
      {
        name = dbUser;
        ensureDBOwnership = true;
      }
    ];
    settings.listen_addresses = "*";
    authentication = lib.mkAfter ''
      host ${dbName} ${dbUser} 10.88.0.0/16 scram-sha-256
    '';
  };

  systemd.services.monica-db-password = {
    description = "Set the Monica PostgreSQL role password";
    after = [ "postgresql-setup.service" ];
    requires = [ "postgresql-setup.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      User = "postgres";
    };
    script = ''
      pw=$(sed -n 's/^DB_PASSWORD=//p' ${cfg.envFile})
      if [ -z "$pw" ]; then
        echo "DB_PASSWORD missing from ${cfg.envFile}" >&2
        exit 1
      fi
      echo "ALTER ROLE ${dbUser} PASSWORD '$pw';" | ${config.services.postgresql.package}/bin/psql -q -d postgres
    '';
  };

  networking.firewall = {
    allowedTCPPorts = [ cfg.port ];
    interfaces."podman*".allowedTCPPorts = [ pgPort ];
  };
}
