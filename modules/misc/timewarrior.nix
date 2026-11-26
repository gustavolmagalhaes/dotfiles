{lib,config,pkgs,...}:
lib.my.mkModule { inherit config; } "misc.timewarrior" "timewarrior" {
  hm.home.packages =  [
    (pkgs.writeShellScriptBin "timew" ''
           callback() {
             pkill -SIGRTMIN+1 waybar
           }
           trap callback EXIT

           ${lib.getExe pkgs.timewarrior} "$@"
           exit "$?"
         '')
  ];
}
