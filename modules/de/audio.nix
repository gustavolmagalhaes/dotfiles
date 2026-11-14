{ lib, config, pkgs, ... }:
lib.my.mkModule { inherit config; } "de.audio" "Audio Settings" {

  security.rtkit.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;
  };

  services.pulseaudio.enable = false;

  hardware.enableAllFirmware = true;

  hardware.firmware = with pkgs; [
    sof-firmware
    alsa-firmware
  ];

  hm.home.packages = with pkgs; [
    pavucontrol
    pwvucontrol
    pulseaudio
    alsa-utils
  ];
}
