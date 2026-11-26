# Host configuration for ten
{ lib, profiles, secrets, config, ... }:
{

  imports = with profiles; [
    # partitions
    disko.server

    server.static_ip


    # Shell
    services.ssh
  ];

  age.secrets.tenCloudflaredTunnelCredentials.file = secrets.tenCloudflaredTunnelCredentials;

  modules.services.cloudflared = {
    enable = true;
    credentialsFile = config.age.secrets.tenCloudflaredTunnelCredentials.path;
  };

  my.networking.wiredInterface = "ens18";


  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  # boot.kernelPackages = pkgs.linuxPackages_latest;

  # Networking
  networking.networkmanager.enable = true;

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
