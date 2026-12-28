{ config, lib, pkgs, ... }:
let
  cfg = config.modules.services.compose-deploy;
  inherit (lib) mkOption types escapeShellArg optionalAttrs;
  useToken = cfg.tokenFile != null;
  envArg = lib.optionalString (cfg.envFile != null)
    "--env-file ${escapeShellArg cfg.envFile}";
in
lib.my.mkModule { inherit config; } "services.compose-deploy"
  "Podman Compose deploys pulled from GitHub"
{
  extraOptions = {
    url = mkOption {
      type = types.str;
      example = "git@github.com:owner/repo.git";
    };
    branch = mkOption { type = types.str; default = "main"; };
    interval = mkOption { type = types.str; default = "1min"; };
    file = mkOption { type = types.str; default = "docker-compose.yml"; };
    envFile = mkOption { type = types.nullOr types.str; default = null; };
    sshKey = mkOption { type = types.nullOr types.str; default = null; };
    tokenFile = mkOption {
          type = types.nullOr types.str;
          default = null;
          description = "File holding a GitHub token, for https:// URLs.";
        };
    postDeploy = mkOption {
      type = types.lines;
      default = "";
      example = "compose exec -T web ./manage.py migrate";
      description = ''
        Shell script run as root from the repo checkout after each successful
        deploy (new revision, or first run after boot, so keep it idempotent).
        `compose` is podman-compose bound to this project. A failure fails the
        unit but is not retried until the next deploy.
      '';
    };
  };

  assertions = [
     {
       assertion = (cfg.sshKey != null) != useToken;
       message = "compose-deploy: set exactly one of sshKey or tokenFile.";
     }
     {
       assertion = lib.hasPrefix "https://" cfg.url == useToken;
       message = "compose-deploy: use an https:// url with tokenFile, an SSH url with sshKey.";
     }
   ];

  virtualisation.podman.enable = true;
  networking.firewall.interfaces."podman*".allowedUDPPorts = [ 53 ];


  programs.ssh.knownHosts."github.com".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";

  systemd.services.compose-deploy = {
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    restartIfChanged = false; # don't kill itself during the rebuild
    path = [
      pkgs.bash
      pkgs.git
      pkgs.openssh
      pkgs.podman-compose
      config.virtualisation.podman.package
    ];
    environment =
          optionalAttrs (cfg.sshKey != null) {
            GIT_SSH_COMMAND = "ssh -i ${escapeShellArg cfg.sshKey} -o IdentitiesOnly=yes";
          }
          // optionalAttrs useToken {
            TOKEN_FILE = cfg.tokenFile;
            GIT_CONFIG_COUNT = "1";
            GIT_CONFIG_KEY_0 = "credential.helper";
            GIT_CONFIG_VALUE_0 =
              ''!f() { echo username=x-access-token; echo "password=$(cat "$TOKEN_FILE")"; }; f'';
          };
    serviceConfig = {
      Type = "oneshot";
      KillMode = "process";
      StateDirectory = "compose-deploy";
      RuntimeDirectory = "compose-deploy";
      RuntimeDirectoryPreserve = true;
    };
    script = ''
      src=/var/lib/compose-deploy/src
      stamp=/run/compose-deploy/rev

      [ -d "$src/.git" ] || git clone ${escapeShellArg cfg.url} "$src"
      git -C "$src" remote set-url origin ${escapeShellArg cfg.url}
      git -C "$src" fetch origin ${escapeShellArg cfg.branch}
      git -C "$src" reset --hard FETCH_HEAD
      rev=$(git -C "$src" rev-parse HEAD)

      if [ "$rev" = "$(cat "$stamp" 2>/dev/null)" ]; then
        exit 0
      fi

      compose() {
        podman-compose -p app -f "$src"/${escapeShellArg cfg.file} ${envArg} "$@"
      }

      compose up -d --build --force-recreate --remove-orphans

      # Stamp first: a failing hook must not recreate the containers every interval.
      echo "$rev" > "$stamp"
    '' + lib.optionalString (cfg.postDeploy != "") ''

      echo "running postDeploy for $rev"
      (
      cd "$src"
      ${cfg.postDeploy}
      )
    '';
  };

  systemd.timers.compose-deploy = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "30s";
      OnUnitInactiveSec = cfg.interval;
      AccuracySec = "1s";
    };
  };
}
