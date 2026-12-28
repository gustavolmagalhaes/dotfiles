# Host configuration for jack1
{ lib, profiles, secrets, config, modulesPath, ... }:
{

  imports = with profiles; [
    # "${modulesPath}/installer/cd-dvd/installation-cd-minimal.nix"
    # partitions
    disko.server

    server.shell

    security.fail2ban

    # Ssh
    services.ssh
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  modules = {
    security = {
      acme = {
        enable = true;
        hostDomain = "jack1.${lib.my.publicDomain}";
      };
    };
    networking = {
      nebula = {
        enable = true;
        isLighthouse = true;
        firewall.allowPinging = true;
        firewall.inbound = [
          { port = 22; proto = "tcp"; group = "gus";}
        ];
      };

      proxy = {
        enable = true;
        sites = [
           {
             domain = "monica.jack1.magellanwolf.win";
             upstream = "https://monica.ten.homelab.magellanwolf.win";
             paths = [ "/mcp" ];
             allowedIPs = [ "160.79.104.0/21" "153.61.208.0/20" "77.54.159.178/32" ];
           }
         ];
      };
    };
  };

  # Networking
  networking.networkmanager.enable = true;

  my.networking.wiredInterface = "ens18";

  # Timezone and Localization
  time.timeZone = "Europe/Lisbon";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "pt_PT.UTF-8";
    LC_IDENTIFICATION = "pt_PT.UTF-8";
    LC_MEASUREMENT = "pt_PT.UTF-8";
    LC_MONETARY = "pt_PT.UTF-8";
    LC_NAME = "pt_PT.UTF-8";
    LC_NUMERIC = "pt_PT.UTF-8";
    LC_PAPER = "pt_PT.UTF-8";
    LC_TELEPHONE = "pt_PT.UTF-8";
    LC_TIME = "pt_PT.UTF-8";
  };

  # Console & X11 Keymap
  console.keyMap = "pt-latin1";

  system.stateVersion = "26.05";
}
