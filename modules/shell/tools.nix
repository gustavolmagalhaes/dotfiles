{lib,config,pkgs,...}:
lib.my.mkModule {inherit config;} "shell.tools" "tools" {
  environment.systemPackages = with pkgs; [
    binutils
  ];
}
