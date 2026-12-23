{ profiles, ... }: {

  imports = [
    profiles.networking.nebula_lighthouse
  ];
  # Forwarding
  boot.kernel.sysctl."net.ipv4.ip_forward" = 1;

  # NAT: masquerade Nebula traffic going into the two LANs
  networking.firewall.extraCommands = ''
    iptables -t nat -A POSTROUTING -s 10.10.0.0/24 -d 192.168.68.0/24 -j MASQUERADE
    iptables -t nat -A POSTROUTING -s 10.10.0.0/24 -d 192.168.1.0/24 -j MASQUERADE
  '';

  modules.networking.nebula = {
    firewall.inbound = [
      { port = "any"; proto = "any"; host = "any"; local_cidr = "192.168.68.0/24"; }
      { port = "any"; proto = "any"; host = "any"; local_cidr = "192.168.1.0/24"; }
    ];
  };
}
