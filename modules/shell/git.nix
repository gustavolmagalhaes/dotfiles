# Git version control
{ lib, config, userFullName, ... }:
lib.my.mkModule {inherit config; } "shell.git" "git" {
  hm.programs.git = {
    enable = true;
    settings.user = {
      name = userFullName;
      email = "g.lobomagalhaes@gmail.com";
    };
  };
}
