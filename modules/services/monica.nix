{ lib, config, secrets, ... }: let
  acmeCfg = config.modules.security.acme;
in lib.my.mkModule { inherit config; } "services.monica" "" {
  age.secrets.monicaAppKey = {
    file = secrets.ten.monicaAppKey;
    owner = "monica";
  };

  extraOptions = {
    enableMCPServer = lib.mkEnableOption "enable monica's mcp server";
  };


  services.monica = {
    enable = true;
    hostname = "monica.${acmeCfg.hostDomain}";
    appKeyFile = config.age.secrets.monicaAppKey.path;

    nginx = {
      forceSSL = true;
      useACMEHost = acmeCfg.hostDomain;
    };

    config = {
      APP_FORCE_URL = true;
      APP_ENV = "production";
      APP_DISABLE_SIGNUP = true;
    };
  };
}
