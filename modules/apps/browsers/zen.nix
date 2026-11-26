{
  lib,
  inputs,
  config,
  pkgs,
  ...
}: let
  istSpaceId = "3f8a9c10-6b4e-4d21-9f0a-1e7c5d8b2a49";
  generalSpaceId = "c6de089c-410d-4206-961d-ab11f988d40a";

  mkExtensionSettings = builtins.mapAttrs (_: pluginId: {
    install_url = "https://addons.mozilla.org/firefox/downloads/latest/${pluginId}/latest.xpi";
    installation_mode = "force_installed";
  });
in
lib.my.mkModule { inherit config; } "apps.browsers.zen" "Zen tho" {
  home-manager.sharedModules = [
    inputs.zen-browser.homeModules.default
  ];

  hm.programs.zen-browser = {
      # --- Global / Top-Level Options ---
      enable = true;
      setAsDefaultBrowser = true;

      policies = {
        ExtensionSettings = mkExtensionSettings {
          "78272b6fa58f4a1abaac99321d503a20@proton.me" = "proton-pass";
          "wappalyzer@crunchlabz.com" = "wappalyzer";
          "{85860b32-02a8-431a-b2b1-40fbd64c9c69}" = "github-file-icons";
        };
        DisableAppUpdate = true;
        DisableTelemetry = true;
        DisablePocket = true;
      };

      nativeMessagingHosts = [
        pkgs.firefoxpwa
      ];

      env = {
        GTK_THEME = "Adwaita";
      };

      # --- Profile-Specific Options ---
      profiles.default = {
        settings = {
          "zen.workspaces.continue-where-left-off" = true;
          "zen.view.compact.hide-tabbar" = true;
          "zen.urlbar.behavior" = "float";
        };

        pinsForce = true;
        pinsForceAction = "remove";
        pins = {
          "GitHub" = {
            id = "48e8a119-5a14-4826-9545-91c8e8dd3bf6";
            url = "https://github.com";
            position = 101;
          };
        };

        keyboardShortcuts = [
          {
            id = "zen-compact-mode-toggle";
            key = "c";
            modifiers = {
              control = true;
              alt = true;
            };
          }
          {
            id = "key_quitApplication";
            disabled = true;
          }
        ];

        presets = {
          betterfox.enable = true;
          catppuccin = {
            enable = true;
            flavor = "Mocha";
            accent = "Mauve";
          };
        };

        userChrome = ''
          @import "catppuccin/userChrome.css";

          #navigator-toolbox {
            background-color: #2b2b2b;
          }

          #TabsToolbar {
            min-height: 28px;
          }

          .tab-icon-image {
            width: 16px;
            height: 16px;
          }
        '';


        spacesForce = true;
        spaces = {
          "General" = {
            id = generalSpaceId;
            position = 1000;
            icon = "G";
          };
          "IST" = {
            id = istSpaceId;
            icon = "🎓";
            position = 2000;
            routes."tecnico" = {
              reference = "https?://(.*\\.)?tecnico\\.ulisboa\\.pt";
              matchType = "regex";
            };
          };
        };
      };
    };
}
