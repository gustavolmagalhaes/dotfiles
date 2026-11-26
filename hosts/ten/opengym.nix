{lib,config,inputs,pkgs,...}:
let
  domain = "opengym-ten.magellanwolf.win";
in {
  imports = [
    inputs.opengym.nixosModules.opengym
  ];

  services.opengym = {
    enable = true;
    apiPort = lib.my.ports.opengym;

    environment = {};

    rpId = domain;
    origin = "https://${domain}";

    adminUids= "TJlrOhy4xHQ0mJpU";

    inviteOnly = true;
    allowGuest = false;

    nginx = {
      enable = true;
      hostName = domain;
      enableACME = false;
    };
  };

  modules.services.cloudflared.tunnels."dd343048-aee3-4d3e-954d-c0d2fc34cf28" = {
    ingress.${domain} = "http://localhost:80"; # nginx port
  };
}
