{ inputs, config, extraArgs, ... }:
{
  imports = [
    inputs.home-manager.nixosModules.home-manager
  ];

  my.homeManager.enable = true;

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";

    extraSpecialArgs = {
      inherit inputs;
    } // extraArgs;
  };
}
