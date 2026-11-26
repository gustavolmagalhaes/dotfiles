# Home Manager configuration bridge and user account definition.
# Inspired by afsc19 and diogotcorreia.
{
  pkgs,
  options,
  config,
  lib,
  user,
  userFullName,
  ...
}:

let
  inherit (lib) mkAliasDefinitions mkOption types;
  mkOpt = type: default: mkOption { inherit type default; };
in
{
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

  config = {
    users.users.${user} = mkAliasDefinitions options.usr;

    usr = {
      isNormalUser = true;
      description = userFullName;
      shell = pkgs.zsh;
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
      hashedPassword = "$y$j9T$xreN9M6KpS2jamDH.0tPn/$i0TWZqX0OZt5j7A0.TOeSfTol6SmNut6gq2b3VMkyXD";
    };

    home-manager.users.${user} =
      lib.mkIf config.my.homeManager.enable
        (mkAliasDefinitions options.hm);

    hm = lib.mkIf config.my.homeManager.enable {
      home.username = user;
      home.homeDirectory = config.my.homeDirectory;
      home.stateVersion = config.system.stateVersion;
      programs.home-manager.enable = true;
    };
  };
}
