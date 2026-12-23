# Greetd display manager with regreet
{ lib, config, pkgs, ... }:
lib.my.mkModule { inherit config; } "de.greetd" "greetings" {
  services.greetd = {
    enable = true;
    settings.default_session.user = "greeter";
  };

  services.displayManager.regreet = {
      enable = true;
      settings = {
        GTK = {
          application_prefer_dark_theme = true;
        };
      };
      theme = {
        name = "Adwaita-dark";
        package = pkgs.gnome-themes-extra;
      };
      font = {
        name = "Cantarell";
        size = 16;
        package = pkgs.cantarell-fonts;
      };
      cursorTheme = {
        name = "Adwaita";
        package = pkgs.adwaita-icon-theme;
      };
    };

  security.pam.services.greetd.enableGnomeKeyring = true;
  security.pam.services.login.enableGnomeKeyring = true;
}
