{ lib, config, pkgs, ... }:
lib.my.mkModule { inherit config; } "de.polkit" "Authentication Agent" {

  security.polkit.enable = true;

  systemd.user.services.soteria = {
    description = "Soteria Polkit authentication agent";
    wantedBy = [ "graphical-session.target" ];
    wants = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.soteria}/bin/soteria";
      Restart = "on-failure";
      RestartSec = 1;
    };
  };

}
