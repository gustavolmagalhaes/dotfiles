{ lib, config, pkgs, ... }:
lib.my.mkModule { inherit config; } "de.cliphist" "Clipboard History" {
  hm.services.cliphist.enable = true;

  hm.home.packages = with pkgs; [
    wl-clipboard
  ];
}
