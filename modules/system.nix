{ pkgs, ... }:
{
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  environment.variables.EDITOR = "nvim";

  environment.systemPackages = with pkgs; [
    wget
    git
  ];
}
