{secrets, config,...}:{
  age.secrets.istSshKey.file = secrets.istSshKey;

  modules.shell = {
    ssh = {
      enable = true;
      matchBlocks = {
        "*.rnl.tecnico.ulisboa.pt" = {
          identityFile = config.age.secrets.istSshKey.path;
        };
      };
    };
  };
}
