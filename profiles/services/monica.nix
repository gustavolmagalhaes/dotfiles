{ config, secrets, ... }: {

  modules = {

    security.acme = {
      enable = true;
      hostDomain = "${config.networking.hostName}.magellanwolf.win";
    };

    service.oci-monica = {
      enable = true;
      version = "6.0.0-preview.3";
      hostname = "monica.${config.modules.security.acme.hostDomain}";
      envFile = secrets.ten.monicaAppKey;
    };

  };

}
