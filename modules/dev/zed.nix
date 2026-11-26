{lib, config, pkgs, ...}:
lib.my.mkModule {inherit config;} "dev.zed" "Zed" {
  hm.home.packages = with pkgs; [
    zed-editor
  ];
}
