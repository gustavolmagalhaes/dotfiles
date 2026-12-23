{ lib, pkgs, config, utils, ...}: let
  inherit (lib)
    mkOption nameValuePair
    types filterAttrs
    mapAttrsToList mapAttrs';


  repoPath = name: "${cfg.dataDir}/${name}";
  pruneClients = filterAttrs (_: c: c.prune != null) cfg.clients;

  clientOptions = {
      options = {
        publicKey = mkOption {
          type = types.str;
          description = "SSH public key of the client, e.g. \"ssh-ed25519 AAAA... laptop\".";
        };

        prune = mkOption {
          default = null;
          description = "Server-side retention for this client's repository. Null disables pruning.";
          type = types.nullOr (types.submodule {
            options = {
              passwordFile = mkOption {
                type = types.path;
                description = "Repository password file, readable by the restic user.";
              };
              keepOpts = mkOption {
                type = types.listOf types.str;
                default = [ "--keep-daily" "7" "--keep-weekly" "4" "--keep-monthly" "6" ];
                description = "Retention flags, one argument per list element.";
              };
              timerConfig = mkOption {
                type = types.attrsOf utils.systemdUtils.unitOptions.unitOption;
                default = { OnCalendar = "weekly"; Persistent = true; };
                description = "When to run the prune. See man systemd.timer.";
              };
            };
          });
        };
      };
  };

  cfg = config.modules.services.restic-server;
  rclone = "${pkgs.rclone}/bin/rclone";
  restic = lib.getExe pkgs.restic;

  nebulaInterface =
    if config.modules.networking.nebula.enable then
      config.modules.networking.nebula.nebulaInterface
    else
      null;

in lib.my.mkModule { inherit config; } "services.restic-server" "" {

  extraOptions = {
    dataDir = mkOption {
      type = types.str;
      description = "Directory holding one restic repository per client.";
    };
    clients = mkOption {
      type = types.attrsOf (types.submodule clientOptions);
      default = { };
      description = "Clients allowed to back up. Each gets its own repository directory and key.";
    };
  };

  users.users.restic = {
    isSystemUser = true;
    group = "restic";
    home = cfg.dataDir;
    # Forced commands run through the login shell, so it must be a real shell, not nologin.
    shell = pkgs.bashInteractive;
    openssh.authorizedKeys.keys = mapAttrsToList (name: c:
      ''restrict,command="${rclone} serve restic --stdio --append-only ${repoPath name}" ${c.publicKey}''
    ) cfg.clients;
  };
  users.groups.restic = { };

  systemd.tmpfiles.rules =
    [ "d ${cfg.dataDir} 0750 restic restic -" ]
    ++ mapAttrsToList (name: _: "d ${repoPath name} 0700 restic restic -") cfg.clients;


  systemd.services = mapAttrs' (name: c:
    nameValuePair "restic-prune-${name}" {
      description = "Prune restic repository for ${name}";
      serviceConfig = {
        Type = "oneshot";
        User = "restic";
        Group = "restic";
        Environment = [ "RESTIC_PASSWORD_FILE=${c.prune.passwordFile}" ];
        ExecStart = utils.escapeSystemdExecArgs (
          [ restic "-r" (repoPath name) "forget" "--prune" "--group-by" "host,tags" ]
          ++ c.prune.keepOpts
        );
      };
    }
  ) pruneClients;

  systemd.timers = mapAttrs' (name: c:
      nameValuePair "restic-prune-${name}" {
        wantedBy = [ "timers.target" ];
        timerConfig = c.prune.timerConfig;
      }
    ) pruneClients;

}
