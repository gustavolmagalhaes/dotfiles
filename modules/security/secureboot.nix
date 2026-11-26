

### Please don't enable this without knowing what you are doing
{ lib, config, inputs, ... }:
lib.my.mkModule { inherit config; } "security.secureboot" "Secret Management" {

  imports = [
    inputs.lanzaboote.nixosModules.lanzaboote
  ];

  boot.loader = {
    efi.canTouchEfiVariables = true;
    systemd-boot.enable = lib.mkForce false;
  };
  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
  };

}
