# Home Manager configuration bridge and user account definition.
# Inspired by afsc19 and diogotcorreia.
{
  inputs,
  pkgs,
  options,
  config,
  lib,
  user,
  userFullName,
  secrets,
  configDir,
  ...
}:

let
  inherit (lib)
    mkAliasDefinitions
    mkIf
    mkMerge
    mkOption
    types
    ;
  mkOpt = type: default: mkOption { inherit type default; };
  cfg = config.my.homeManager;
in
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  options = {
    my.homeManager.enable = lib.mkEnableOption
      "Home Manager integration for the primary user";

    hm = mkOption {
      type = types.attrs;
      default = {};
      description = "Home Manager configuration for the primary user";
    };

    usr = mkOption {
      type = types.attrs;
      default = {};
      description = "NixOS user configuration for the primary user";
    };

    my = {
      homeDirectory = mkOpt types.path config.users.users.${user}.home;
      configHome = mkOpt types.path "${config.my.homeDirectory}/.config";
    };
  };

  config = mkMerge [
    {
      users.users.${user} = mkAliasDefinitions options.usr;

      usr = {
        isNormalUser = true;
        description = userFullName;
        shell = pkgs.zsh;
        extraGroups = [
          "networkmanager"
          "wheel"
          "dialout"
        ];
        hashedPassword = "$y$j9T$xreN9M6KpS2jamDH.0tPn/$i0TWZqX0OZt5j7A0.TOeSfTol6SmNut6gq2b3VMkyXD";
      };
    }

    (mkIf cfg.enable {
      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        backupFileExtension = "backup";
        extraSpecialArgs = {
          inherit
            inputs
            user
            userFullName
            secrets
            configDir
            ;
        };
        users.${user} = mkAliasDefinitions options.hm;
      };

      hm = {
        home.username = user;
        home.homeDirectory = config.my.homeDirectory;
        home.stateVersion = config.system.stateVersion;
        programs.home-manager.enable = true;
      };
    })
  ];
}
