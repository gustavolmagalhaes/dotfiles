{...}: let
  nebulaIps = {
    jack1 = "10.67.67.1";
    king = "10.67.67.2";
    ten = "10.67.67.10";
  };
in {
  email = "g.lobomagalhaes@gmail.com";
  homelabDomain = "homelab.magellanwolf.win";


  homelab = {

    ten = "192.168.68.30";
    queen = "192.168.68.32";
    king = "192.168.68.33";
    viper = "192.168.68.87";

    pve = "192.168.68.90";
  };

  nebula = {
    adminGroup = "gus";
    subnet = "10.67.67.0/24";

    hosts = nebulaIps;

    lighthouses = {
      ${nebulaIps.jack1} = [ "world.jack1.magellanwolf.win:4242" ];
    };

    unsafeRoutes = {
      king = [ "192.168.68.0/24" ];
    };

  };

  shellies = {

  };
}
