{lib, config, options, ... }:
let
  hmOpts = options.home-manager.users.type.getSubOptions [];
in
lib.my.mkModule { inherit config; } "shell.ssh" "ssh" {
  extraOptions = {
      matchBlocks = lib.mkOption {
        type = hmOpts.programs.ssh.matchBlocks.type;
        default = {};
        description = "Per-host Home Manager SSH matchBlocks.";
      };
    };


  hm.programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    settings = config.modules.shell.ssh.matchBlocks;
  };
}
