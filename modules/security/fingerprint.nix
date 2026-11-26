{ lib, config, pkgs, ... }:
lib.my.mkModule { inherit config; } "security.fingerprint" "Fingerprint" {

  services.fprintd.enable = true;
  # services.fprintd.tod.enable = true;

  # services.fprintd.tod.driver = pkgs.libfprint-2-tod1-goodix;

}
