{
  pkgs,
  lib,
  config,
  ...
}:
lib.my.mkModule { inherit config; } "apps.media.stremio" "stremio" {
  hm.home.packages = with pkgs; [
    # stremio-enhanced
    stremio-linux-shell
  ];
#
#   xdg.desktopEntries.stremio-enhanced = {
#     name = "Stremio Enhanced";
#     exec = "${lib.getExe pkgs.stremio-enhanced}/bin/stremio-enhanced";
#     icon = "video-x-generic";
#     categories = [
#       "AudioVideo"
#       "Video"
#     ];
#     comment = "Electron-based Stremio desktop client with plugins and themes support";
#   };
}
