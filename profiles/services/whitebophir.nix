{ lib, config, ... }:
let
  domain = "whiteboard-ten.${lib.my.publicDomain}";
  cfg = config.modules.services.whitebophir;
in {
  modules.services.whitebophir.enable = true;

  modules.services.cloudflared.tunnels."dd343048-aee3-4d3e-954d-c0d2fc34cf28" = {
    ingress.${domain} = "http://${cfg.listenAddress}:${toString cfg.port}";
  };
}
