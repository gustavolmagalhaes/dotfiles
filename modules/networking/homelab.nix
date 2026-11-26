{lib,config,configDir,...}:let
  # lib.my.homelab is `{ <hostname> = <ip>; }`; networking.hosts wants
  # `{ <ip> = [ <hostname> ... ]; }`, so invert it.
  hosts = lib.mapAttrsToList (name: ip: { inherit ip name; }) lib.my.homelab;

  hostsByIp = lib.foldl' (
    acc: { ip, name }: acc // { ${ip} = (acc.${ip} or [ ]) ++ [ name ]; }
  ) { } hosts;
in lib.my.mkModule { inherit config; } "networking.homelab" "connect to homelab networking" {

  security.pki.certificateFiles = [
    "${configDir}/certs/viper.lan.crt"
  ];

  networking.hosts = hostsByIp;

  # environment.etc."ssl/certs/viper.lan.crt".source = configDir + /certs/viper.lan.crt;

}
