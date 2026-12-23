{ lib, config, pkgs, ...}:
lib.my.mkModule { inherit config; } "apps.typst" "" {
  hm.home.packages = with pkgs; [
    unstable.typst
    tinymist
  ];
}
