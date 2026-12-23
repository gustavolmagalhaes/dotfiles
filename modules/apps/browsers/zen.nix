{
  lib,
  inputs,
  config,
  pkgs,
  ...
}: let
  # Helper to build force-installed AMO extension policies
  mkExtensionSettings = builtins.mapAttrs (_: pluginId: {
    install_url = "https://addons.mozilla.org/firefox/downloads/latest/${pluginId}/latest.xpi";
    installation_mode = "force_installed";
  });

  spaces = {
    "General" = {
      position = 1000;
      icon = "G";
    };

    "IST" = {
      position = 2000;
      icon = "🎓";
      routes."tecnico" = {
        reference = "https?://(.*\\.)?tecnico\\.ulisboa\\.pt";
        matchType = "regex";
      };
    };
  };

  extensions = {
    "78272b6fa58f4a1abaac99321d503a20@proton.me" = "proton-pass";
    "wappalyzer@crunchlabz.com" = "wappalyzer";
    "{85860b32-02a8-431a-b2b1-40fbd64c9c69}" = "github-file-icons";
  };

  customUserChrome = ''
    @import "catppuccin/userChrome.css";

    #TabsToolbar {
      min-height: 28px;
    }

    .tab-icon-image {
      width: 16px;
      height: 16px;
    }
  '';
in
lib.my.mkModule { inherit config; } "apps.browsers.zen" "Zen tho" {
  home-manager.sharedModules = [
    inputs.zen-browser.homeModules.default
  ];

  hm.programs.zen-browser = {
    enable = true;
    setAsDefaultBrowser = true;

    nativeMessagingHosts = [
      pkgs.firefoxpwa
    ];

    env = {
      GTK_THEME = "Tokyonight";
    };

    policies = {
      ExtensionSettings = mkExtensionSettings extensions;
      DisableAppUpdate = true;
      DisableTelemetry = true;
      DisablePocket = true;
    };

    profiles.default = {
      settings = {
        "zen.workspaces.continue-where-left-off" = true;
        "zen.view.compact.hide-tabbar" = true;
        "zen.urlbar.behavior" = "float";
      };

      presets = {
        betterfox.enable = true;
        catppuccin = {
          enable = true;
          flavor = "Mocha";
          accent = "Mauve";
        };
      };

      userChrome = customUserChrome;

      pinsForce = true;
      pinsForceAction = "remove";
      pins = {
        "Fenix" = {
          url = "https://fenix.tecnico.ulisboa.pt";
          position = 100;
          isEssential = true;
        };
        "GitHub" = {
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

      spacesForce = true;

      inherit spaces;
    };
  };
}
