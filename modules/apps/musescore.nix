{lib,config,pkgs,...}:
lib.my.mkModule { inherit config; } "apps.musescore" "musescore" {
  hm.home.packages = with pkgs; [
    musescore
    muse-sounds-manager
  ];
}
