{lib,config,secrets,user,...}:
lib.my.mkModule { inherit config; } "shell.apikeys" "APIKEYS" {
  age.secrets = {
    claudeapi = {
      file = secrets.claudeapi;
      owner = user;
    };
  };
}
