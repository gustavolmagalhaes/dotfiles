# Host configuration for four (Raspberry Pi 4, 2GB, colocation, DHCP)
{ lib, profiles, modulesPath, config, secrets, ... }:
{
  imports = [
    "${modulesPath}/installer/sd-card/sd-image-aarch64.nix"
    profiles.server.shell
    profiles.services.ssh
  ];

  # `nix build .#nixosConfigurations.four.config.system.build.sdImage`
  sdImage.compressImage = true;

  boot.loader.grub.enable = false;
  boot.loader.generic-extlinux-compatible.enable = true;

  # 2GB of RAM: compress swap in memory and keep the nix daemon lean
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };
  nix.settings = {
    max-jobs = 1;
    cores = 2;
    trusted-users = [ "gus" ];
  };

  # Battery backup HAT, read it with `battery`
  modules.hardware.upsHatB.enable = true;

  # Colocation: no static address, plain DHCP on the onboard NIC
  networking.useDHCP = lib.mkDefault true;
  networking.networkmanager.enable = false;
  my.networking.wiredInterface = "end0";

  # Nebula needs DNS to find its lighthouse, so never depend on the resolvers DHCP hands out.
  # The metric must stay below nebula's unsafe_routes (1000): dhcpcd defaults to 1000+ifindex,
  # which sends LAN traffic into the tunnel when four sits on the homelab subnet.
  networking.nameservers = [ "1.1.1.1" "9.9.9.9" ];
  networking.dhcpcd.extraConfig = ''
    nohook resolv.conf

    interface ${config.my.networking.wiredInterface}
    metric 100
  '';

  modules.networking.nebula = {
    enable = true;
    firewall.allowPinging = true;
    firewall.inbound = [
      { port = 22; proto = "tcp"; groups = [ lib.my.nebula.adminGroup ]; }
    ];
  };

  # Wi-Fi access point on the onboard radio (5 GHz), internet-only for clients
  age.secrets.wifiPassword.file = secrets.four.wifiPassword;

  networking.networkmanager.unmanaged = [ "wlan0" ];
  networking.interfaces.wlan0.ipv4.addresses = [{
    address = "10.0.0.1";
    prefixLength = 24;
  }];

  services.hostapd = {
    enable = true;
    radios.wlan0 = {
      band = "5g";
      channel = 36; # non-DFS
      countryCode = "PT";
      networks.wlan0 = {
        ssid = "four";
        authentication = {
          mode = "wpa2-sha1";
          wpaPasswordFile = config.age.secrets.wifiPassword.path;
        };
        settings.ieee80211w = lib.mkForce 0;
      };
    };
  };

  services.dnsmasq = {
    enable = true;
    resolveLocalQueries = false;
    settings = {
      interface = "wlan0";
      bind-interfaces = true;
      dhcp-range = "10.0.0.10,10.0.0.200,12h";
      dhcp-option = [ "option:router,10.0.0.1" "option:dns-server,10.0.0.1" ];
      server = [ "1.1.1.1" "9.9.9.9" ];
    };
  };

  networking.firewall.interfaces.wlan0 = {
    allowedUDPPorts = [ 53 67 ];
    allowedTCPPorts = [ 53 ];
  };

  # NAT only out of the wired uplink, so clients never reach the nebula mesh
  networking.nat = {
    enable = true;
    internalInterfaces = [ "wlan0" ];
    externalInterface = "end0";
  };

  time.timeZone = "Europe/Lisbon";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "pt-latin1";

  system.stateVersion = "26.05";
}
