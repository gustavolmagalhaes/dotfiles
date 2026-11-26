{config,lib,...}:
let
  interface = config.my.networking.wiredInterface;
  hostname = config.networking.hostName;
  ipv4 = builtins.getAttr hostname lib.my.homelab;
in {
  networking.useDHCP = false;   # disable global DHCP so it doesn't fight your static config


  networking.interfaces.${interface} = {
    useDHCP = false;
    ipv4.addresses = [{
      address = ipv4;
      prefixLength = 24;
    }];
  };

  networking.defaultGateway = {
    address = "192.168.68.1";
    interface = interface;
  };

  networking.nameservers = [ "1.1.1.1" "9.9.9.9" ];
}
