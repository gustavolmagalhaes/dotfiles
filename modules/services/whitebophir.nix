{ lib, config, ... }:
let
  cfg = config.modules.services.whitebophir;
in
lib.my.mkModule { inherit config; } "services.whitebophir" "WBO collaborative whiteboard" {
  extraOptions = {
    listenAddress = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Address the whiteboard server listens on.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = lib.my.ports.whitebophir;
      description = "Port the whiteboard server listens on.";
    };
  };

  services.whitebophir = {
    enable = true;
    inherit (cfg) listenAddress port;
  };
}
