{lib, config, pkgs, ...}:
lib.mkModule {inherit config;} "dev.zed" "Zed" {
  hm.home.packages = with pkgs; [
    zed-editor
  ];
}
