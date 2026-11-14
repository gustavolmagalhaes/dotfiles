{ lib, config, pkgs, ... }:
lib.my.mkModule { inherit config; } "de.nautilus" "File Manager" {

  services.gvfs.enable = true;

  hm.home.packages = with pkgs; [
    nautilus
  ];
}
