{ lib, config, pkgs, ... }:
let
  cfg = config.modules.apps.utils.trilium-client;

  # Set the sync server on the app itself, so it also applies from the launcher
  # without needing a new login session.
  trilium = pkgs.symlinkJoin {
    name = "trilium-desktop-synced";
    paths = [ pkgs.trilium-desktop ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/trilium \
        --set TRILIUM_SYNC_SYNCSERVERHOST ${lib.escapeShellArg cfg.syncServer}
    '';
  };
in
lib.my.mkModule { inherit config; } "apps.utils.trilium-client" "Trilium Notes desktop client" {
  extraOptions.syncServer = lib.mkOption {
    type = lib.types.str;
    default = "https://trilium.ten.${lib.my.homelabDomain}";
    description = "URL of the Trilium server to sync with";
  };

  hm.home.packages = [ trilium ];
}
