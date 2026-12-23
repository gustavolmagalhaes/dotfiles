{ lib, config, pkgs, ... }:
lib.my.mkModule { inherit config; } "hardware.bluetooth" "Bluetooth pretty self explanatory" {
  # Enable bluetooth stack
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  hm.home.packages = with pkgs; [
    # Enable bluetooth TUI
    bluetui
  ];

}
