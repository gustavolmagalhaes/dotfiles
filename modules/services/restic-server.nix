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

in lib.my.mkModule { inherit config; } "services.restic-server" "append-only restic repositories over SSH" {

  extraOptions = {
    dataDir = mkOption {
      type = types.str;
      description = "Directory holding one restic repository per client.";
    };
    clients = mkOption {
      type = types.attrsOf (types.submodule clientOptions);
      default = { };
      description = ''
        Clients allowed to back up. Each gets its own repository directory and key.
        Names must match the client's nebula host name.
      '';
    };
  };

  # Let clients reach sshd over nebula; the key's forced command limits what they can do.
  modules.networking.nebula.firewall.inbound = map (name: {
    port = lib.my.ports.ssh;
    proto = "tcp";
    host = name;
  }) (lib.attrNames cfg.clients);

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
      # The repository only exists after the client's first backup.
      unitConfig.ConditionPathExists = "${repoPath name}/config";
      serviceConfig = {
        Type = "oneshot";
        User = "restic";
        Group = "restic";
        CacheDirectory = "restic-prune-${name}";
        CacheDirectoryMode = "0700";
        Environment = [
          "RESTIC_PASSWORD_FILE=${c.prune.passwordFile}"
          "RESTIC_CACHE_DIR=/var/cache/restic-prune-${name}"
        ];
        # Clears only stale locks, left behind by interrupted backups.
        ExecStartPre = utils.escapeSystemdExecArgs [ restic "-r" (repoPath name) "unlock" ];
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
