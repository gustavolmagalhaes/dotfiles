{ profiles, secrets, lib, ... }:
{

  imports = with profiles; [
    ssh.ist
    ssh.homelab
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
      browsers.enable = true;
      utils.enable = true;


      utils.khal.enable = false;
      utils.chroncal.enable = true;
      spicetify.enable = true;
      zapfast.enable = true;
      prismlauncher.enable = true;
      alacritty.enable = true;

      musescore.enable = true;
    };
    security = {
      secureboot.enable = true;
      gaze = {
        enable = true;
        ir_camera_path = "/dev/video2";
      };
      enable = true;
    };
    networking = {
      ist.enable = true;
      homelab.enable = true;
      wireguard = {
        enable = true;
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
    EDITOR = "zeditor";
  };
}
