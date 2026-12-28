# Host configuration for ace
{ profiles, pkgs, ... }:
{

  imports = [
    profiles.laptop



    # Shell
    profiles.shell.essential
  ];

  # Bootloader
  #
  # boot.loader = {
  #   efi.canTouchEfiVariables = true;
  #   systemd-boot.enable = lib.mkForce false;
  # };
  # boot.lanzaboote = {
  #   enable = true;
  #   pkiBundle = "/var/lib/sbctl";
  # };

  # boot.loader.systemd-boot.enable = true;
  # boot.loader.efi.canTouchEfiVariables = true;
  #

  # Build aarch64 images (e.g. hosts/four SD image) here through QEMU user emulation
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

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
  services.xserver.xkb = {
    layout = "pt";
    variant = "";
    options = "caps:ctrl_modifier";
  };
  console.keyMap = "pt-latin1";

  # Monitors
  my.config = {
    graphical.monitors = [
      {
        name = "eDP-1"; # 1920x1200
        primary = true;
        position = {
          x = 176;
          y = 1080;
        };
      }
      {
        name = "HDMI-A-1";
        position = {
          x = 0;
          y = 0;
        };
      }
    ];
  };

  system.stateVersion = "26.05";
}
