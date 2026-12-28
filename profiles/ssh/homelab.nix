{secrets, config,...}:{
  age.secrets.homelabSshKey = {
    file = secrets.homelabSshKey;
    owner = "gus";
  };

  modules.shell = {
    ssh = {
      enable = true;
      matchBlocks = {
        "viper" = {
          hostname = "viper.lan";
          user = "root";
          identityFile = config.age.secrets.homelabSshKey.path;
        };
      };
    };
  };
}
