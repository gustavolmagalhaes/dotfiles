{lib,config,pkgs,...}:
lib.my.mkModule {inherit config;} "apps.utils.taskwarrior" "tasks" {

#   hm.programs.taskwarrior = {
#
#   };
#
#   hm.services.taskwarrior-sync = {
#     enable = true;
#     frequency = "*:0/15";
#   };

}
