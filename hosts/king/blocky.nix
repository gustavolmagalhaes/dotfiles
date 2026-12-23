{lib,...}:let
  inherit (lib.my)
    homelab
    ports;
in {
  services.blocky = {
    enable = true;
    settings = {
      ports.dns = ports.dns;
      upstreams.groups.default = [
        "https://one.one.one.one/dns-query"
        "https://dns.quad9.net/dns-query"
      ];
      bootstrapDns = {
        upstream = "https://one.one.one.one/dns-query";
        ips = [ "1.1.1.1" "1.0.0.1" ];
      };
      blocking = {
        denylists.ads = [
          "https://raw.githubusercontent.com/StevenBlack/hosts/master/hosts"
        ];
        clientGroupsBlock.default = [ "ads" ];
      };
      caching = {
        minTime = "5m";
        maxTime = "30m";
        prefetching=true;
      };
      customDNS.mapping = {
        "viper.lan" = homelab.viper;
        "lan" = homelab.queen;
      };
    };
  };

  networking.firewall.allowedUDPPorts = [ 53 ];
  networking.firewall.allowedTCPPorts = [ 53 ];

}
