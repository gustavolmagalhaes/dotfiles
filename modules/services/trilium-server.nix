{ lib, config, inputs, ... }: let

  cfg = config.modules.services.trilium-server;
  acmeCfg = config.modules.security.acme;

  domain = acmeCfg.hostDomain;
  port = lib.my.ports.trilium-server;
in lib.my.mkModule { inherit config; } "services.trilium-server" "" {

  extraOptions = {
    dataDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/trilium-server";
      description = "describes data directory";
    };
  };

  services.trilium-server = {
    enable = true;
    inherit port;

    # package = inputs.trilium-notes.packages.x86_64-linux.server;
    # sooo buggy omg

    # Optional; these are the defaults
    host = "127.0.0.1";
    dataDir = cfg.dataDir;
  };

  services.nginx = {
    enable = true;
    virtualHosts."trilium.${domain}" = {
      forceSSL = true;
      useACMEHost = domain;
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString port}";
        proxyWebsockets = true;
        recommendedProxySettings = true;
        extraConfig = "client_max_body_size 0;"; # no upload limit
      };
    };
  };
}
