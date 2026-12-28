{ lib, config, ... }:
lib.my.mkModule { inherit config; } "apps.zathura" "Zathura PDF Viewer" {
  hm.programs.zathura = {
    enable = true;
    options = {
      selection-clipboard = "clipboard";
      recolor = "false"; # open documents with their original colors by default
      sandbox = "none"; # fix links not opening on browser
    };
  };

  hm.xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      # Use Zathura as default PDF viewer
      "application/pdf" = [ "org.pwmt.zathura.desktop" ];
    };
  };
}
