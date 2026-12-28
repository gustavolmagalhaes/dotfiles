{...}: let
  nebulaHosts = {
    jack1 = "10.67.67.1";
    king = "10.67.67.2";
    four = "10.67.67.4";
    ten = "10.67.67.10";
  };
  publicDomain = "magellanwolf.win";

in {
  email = "g.lobomagalhaes@gmail.com";
  inherit publicDomain;
  homelabDomain = "homelab.${publicDomain}";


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

    hosts = nebulaHosts;

    lighthouses = {
      ${nebulaHosts.jack1} = [ "world.jack1.${publicDomain}:4242" ];
      ${nebulaHosts.king} = [ "world.king.${publicDomain}:4242"];
    };

    unsafeRoutes = {
      king = [ "192.168.68.0/24" ];
    };

  };

  shellies = {

  };
}
