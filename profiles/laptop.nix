{ profiles, secrets, lib, ... }:
{

  imports = with profiles; [
    ssh.ist
    ssh.homelab
    nvim.laptop
  ];

  # Home Manager is opt-in; servers simply don't set this.
  my.homeManager.enable = true;

  modules = {
    hardware = {
      bluetooth.enable = true;
    };

    misc.timewarrior.enable = true;

    shell.git.enable = true;
    shell.apikeys.enable = true;


    dev.enable = true;
    de.enable = true;
    apps = {
      enable = true;

      browsers.enable = true;

      utils.enable = true;
      utils.khal.enable = false;
      utils.chroncal.enable = true;
      utils.cloudflare_warp.enable = false;
    };
    security = {
      secureboot.enable = true;
      gaze = {
        enable = true;
        ir_camera_path = "/dev/video2";
      };
      agenix.enable = true;
      fingerprint.enable = true;
    };
    networking = {
      ist.enable = true;
      homelab.enable = true;
      nebula = {
        enable= true;
        isLighthouse = false;
      };
      wireguard = {
        enable = false; #temp
        interfaces.wg0 = {
          ips = [ "10.67.67.67/24" ];
          privateKeySecret = secrets.ace.wireguardPrivateKey;
          dns = ["10.67.67.1"];
          peers = [
            {
              publicKey = lib.my.wgKeys.king;
              endpoint = "vpn.magellanwolf.win:${toString lib.my.ports.wireguard}";
              allowedIPs = [
                "10.67.67.0/24"
                "192.168.68.0/24"
              ];
              persistentKeepalive = 25;
            }
          ];
        };
      };
    };
  };


  hm.home.sessionVariables = {
    TERMINAL = "ghostty +new-window";
    BROWSER = "zen-beta";
  };
}
