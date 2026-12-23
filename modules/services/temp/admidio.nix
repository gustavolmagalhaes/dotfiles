{ lib, config, secrets, ... }: let
  acmeCfg = config.modules.security.acme;
  host = "admidio.${acmeCfg.hostDomain}";
  port = 8081;
  podman = "${config.virtualisation.podman.package}/bin/podman";
in lib.my.mkModule { inherit config; } "services.temp.admidio" "" {
  # MARIADB_PASSWORD=... and MARIADB_ROOT_PASSWORD=...
  age.secrets.admidioEnv.file = secrets.ten.admidioEnv;
  # ADMIDIO_DB_PASSWORD=... (same value as MARIADB_PASSWORD)

  virtualisation.podman.enable = true;
  virtualisation.oci-containers.backend = "podman";

  virtualisation.oci-containers.containers = {
    admidio-db = {
      image = "docker.io/library/mariadb:11.4";
      environment = {
        MARIADB_DATABASE = "admidio";
        MARIADB_USER = "admidio";
        MARIADB_RANDOM_ROOT_PASSWORD = "1";
      };
      environmentFiles = [ config.age.secrets.admidioEnv.path ];
      volumes = [ "admidio-db:/var/lib/mysql" ];
      extraOptions = [ "--network=admidio" ];
    };

    admidio = {
      image = "docker.io/admidio/admidio:5.0";
      dependsOn = [ "admidio-db" ];
      ports = [ "127.0.0.1:${toString port}:8080" ];
      environment = {
        ADMIDIO_DB_TYPE = "mysql";
        ADMIDIO_DB_HOST = "admidio-db:3306";
        ADMIDIO_DB_NAME = "admidio";
        ADMIDIO_DB_USER = "admidio";
        ADMIDIO_ROOT_PATH = "https://${host}";
        TZ = "Europe/Lisbon";
      };
      environmentFiles = [ config.age.secrets.admidioEnv.path ];
      volumes = [
        "admidio-files:/opt/app-root/src/adm_my_files"
        "admidio-plugins:/opt/app-root/src/adm_plugins"
        "admidio-themes:/opt/app-root/src/themes"
      ];
      extraOptions = [ "--network=admidio" ];
    };
  };

  systemd.services.admidio-network = {
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = "${podman} network exists admidio || ${podman} network create admidio";
  };

  systemd.services.podman-admidio-db = {
    requires = [ "admidio-network.service" ];
    after = [ "admidio-network.service" ];
  };

  # let containers on Podman bridges reach aardvark-dns
  # * nftables
  # + iptables
  networking.firewall.interfaces."podman*".allowedUDPPorts = [ 53 ];

  services.nginx = {
    enable = true;
    virtualHosts.${host} = {
      forceSSL = true;
      useACMEHost = acmeCfg.hostDomain;
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString port}";
        recommendedProxySettings = true;
      };
    };
  };
}
