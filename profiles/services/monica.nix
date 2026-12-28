{ config, secrets, lib, ... }: {

  age.secrets.monicaEnv = {
    file = secrets.ten.monicaAppKey;
  };

  modules = {
    services.oci-monica = {
      enable = true;
      version = "latest-apache";
      hostname = "monica.${config.modules.security.acme.hostDomain}";
      envFile = config.age.secrets.monicaEnv.path;
      port = lib.my.ports.monica;
      nginx.enable = true;
      listenAddress = "127.0.0.1";
    };
  };

}
