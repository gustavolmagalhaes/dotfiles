{ lib, config,... }:
lib.my.mkModule { inherit config; } "apps.utils.kdeconnect" "KDEConnect" {

  programs.kdeconnect.enable = true;

  hm.services.kdeconnect = {
    enable =true;
    indicator = true;
  };

  networking.firewall = rec {
    allowedTCPPortRanges = [ { from = 1714; to = 1764;} ];
    allowedUDPPortRanges = allowedTCPPortRanges;
  };
}
