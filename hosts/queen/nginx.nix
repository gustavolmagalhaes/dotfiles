# Reverse proxy for *.lan: each name maps to a LAN backend.
{ lib, secrets,config,... }:
let
  # Hostname (without .lan) -> upstream URL
  proxies = {
    opengym = "http://${toString lib.my.homelab.ten}:${toString 80}";
    baikal = "https://baikal.viper.lan";  # viper.lan IP is not in lib/ips.nix yet
  };
in
{
  age.secrets.iot = {
    file = secrets.queen.iot;
    owner = "nginx";
  };

  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    recommendedOptimisation = true;

    virtualHosts = {
      # Unknown names get a 404 instead of falling through to the first vhost.
      "_" = {
        default = true;
        locations."= /devices.json" = {
          alias = "${config.age.secrets.iot.path}";
        };
        locations."/" = {
          return = "404";
        };
      };
    }
    // lib.mapAttrs' (
      name: upstream:
      lib.nameValuePair "${name}.lan" {
        locations."/" = {
          proxyPass = upstream;
          proxyWebsockets = true;
        };
      }
    ) proxies;
  };

  networking.firewall.allowedTCPPorts = [ 80 ];
}
