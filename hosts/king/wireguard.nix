{secrets,lib,config,...}:let
  inherit (lib.my)
    wgKeys;
in {

  boot.kernel.sysctl = {
    "net.ipv4.ip_forward" = 1;
    "net.ipv6.conf.all.forwarding" = 1;
  };



  modules.services.wireguard-server = {
    enable = false;
    privateKeySecret = secrets.king.wireguardPrivateKey;
    subnet = "10.67.67";
    interface = "wg0";
    peers = [
      { # ace
        publicKey = wgKeys.ace;
        lastOctect = 67;
      }
      {
        publicKey = wgKeys.phone;
        lastOctect = 2;
      }
    ];
  };

  networking.nftables.enable = true;
  # networking.firewall.extraForwardRules = ''
  #    iifname "wg0" oifname "${config.my.networking.wiredInterface}" accept
  #    iifname "${config.my.networking.wiredInterface}" oifname "wg0" ct state established,related accept
  #  '';
}
