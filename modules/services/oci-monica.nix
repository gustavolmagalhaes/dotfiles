{ lib, config, pkgs, ... }:
let
  cfg = config.modules.services.oci-monica;

  inherit (lib) mkIf;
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

    port = lib.mkOption {
      type = lib.types.int;
      default = 80;
    };

    nginx.enable = lib.mkEnableOption "an nginx virtual host for Monica";

    hostname = lib.mkOption {
      type = lib.types.str;
      default = "monica.lan";
      description = "Name users reach Monica under. Used for APP_URL.";
    };

    dataDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/monica";
      description = "Host directory for uploaded files and other persistent state.";
    };

    listenAddress = lib.mkOption {
        type = lib.types.str;
        default = "0.0.0.0";
        description = "Host IP address on which Monica is published.";
      };

    envFile = lib.mkOption {
      type = lib.types.path;
      description = "Environment file (agenix) containing APP_KEY and DB_PASSWORD.";
    };
  };

  virtualisation.podman.enable = true;
  virtualisation.oci-containers.backend = "podman";

  virtualisation.oci-containers.containers.monica = {
    image = "ghcr.io/monicahq/monica:${cfg.version}";
    extraOptions = [ "--sysctl=net.ipv4.ip_unprivileged_port_start=80" ];
    ports = [ "${cfg.listenAddress}:${toString cfg.port}:80" ];
    environmentFiles = [ cfg.envFile ];
    environment = {
      APP_ENV = "production";
      APP_DEBUG = "false";
      APP_URL = "https://${cfg.hostname}";
      MONICA_SELF_HOSTED = "true";
      TRUSTED_PROXIES = "*";

      DB_CONNECTION = "sqlite";
      DB_DATABASE = "/var/www/html/storage/database.sqlite";
    };
    volumes = [ "${cfg.dataDir}/storage:/var/www/html/storage" ];
  };

  services.nginx = mkIf cfg.nginx.enable {
    enable = true;
    recommendedProxySettings = true;
    virtualHosts.${cfg.hostname} = {
      useACMEHost = config.modules.security.acme.hostDomain;
      forceSSL = true;
      locations."/" = {
        proxyPass = "http://${cfg.listenAddress}:${toString cfg.port}";
        proxyWebsockets = true;
      };
    };
  };

  systemd.tmpfiles.rules = [
    "d ${cfg.dataDir} 0750 33 33 -"
    "d ${cfg.dataDir}/storage 0750 33 33 -"
    "f ${cfg.dataDir}/storage/database.sqlite 0640 33 33 -"
  ];

  systemd.services.monica-set-admin = {
      description = "Verify and promote Monica v6 admin user";
      after = [ "podman-monica.service" ];
      requires = [ "podman-monica.service" ];
      wantedBy = [ "multi-user.target" ];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };

      script = ''
        monica() {
          ${config.virtualisation.podman.package}/bin/podman exec -u www-data -e XDG_CONFIG_HOME=/tmp monica php artisan "$@"
        }

        # The container can be "started" before Laravel is ready
        for _ in $(seq 30); do
          monica migrate:status >/dev/null 2>&1 && break
          sleep 2
        done

        monica tinker --execute='
          $u = App\Models\User::where("email", "${lib.my.email}")->first();
          if (!$u) { echo "User not registered yet; skipping.\n"; return; }
          $u->forceFill(["email_verified_at" => now(), "is_active" => true])->save();
          Illuminate\Support\Facades\DB::table("administrators")->updateOrInsert(
            ["user_id" => $u->id],
            ["granted_by_user_id" => $u->id, "created_at" => now(), "updated_at" => now()]
          );
          echo "Admin verified and granted.\n";
        '
      '';
    };

  networking.firewall = {
    interfaces."podman*".allowedUDPPorts = [ lib.my.ports.dns ];
  };
}
