{ lib, config, ... }:
lib.my.mkModule { inherit config; } "security.fingerprint" "Fingerprint" {

  services.fprintd.enable = true;
  # Package is patched to my goodix sensor

}
