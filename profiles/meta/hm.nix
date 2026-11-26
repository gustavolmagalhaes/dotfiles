{options,config,pkgs,lib,user,...}:
let
  inherit (lib) mkAliasDefinitions mkOption types;
  mkOpt = type: default: mkOption { inherit type default; };

in {

  options = {
    hm = mkOption {
      type = types.attrs;
      default = { };
      description = "Home Manager configuration for the primary user";
    };
  };

  config.home-manager.users.${user} = mkAliasDefinitions options.hm;
  config = {
    hm.home.username = user;
    hm.home.homeDirectory = config.my.homeDirectory;
    hm.programs.home-manager.enable = true;
    hm.home.stateVersion = config.system.stateVersion;
  };
}
