# Restic client: backs up local directories to a host running services.restic-server.
# Trigger manually with `systemctl start restic-backups-homelab`; inspect or restore
# with the `restic-homelab` wrapper (e.g. `restic-homelab snapshots`).
{ lib, config, utils, ... }: let
  inherit (lib) mkOption types;

  cfg = config.modules.services.restic;

  backupName = "homelab";
  stateDir = "restic-client";

  # The server's forced command picks the repository from the key, so whatever
  # restic appends to this command line is ignored.
  sshCommand = lib.concatStringsSep " " [
    "${config.programs.ssh.package}/bin/ssh"
    "-i ${cfg.sshKeyFile}"
    "-p ${toString cfg.port}"
    "-o BatchMode=yes"
    "-o IdentitiesOnly=yes"
    "-o ServerAliveInterval=60"
    "-o StrictHostKeyChecking=accept-new"
    "-o UserKnownHostsFile=/var/lib/${stateDir}/known_hosts"
    "${cfg.user}@${cfg.server}"
  ];

in lib.my.mkModule { inherit config; } "services.restic" "backups to a restic-server host" {

  extraOptions = {
    paths = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "/var/lib/monica" "/home/gus/Documents" ];
      description = "Directories to back up.";
    };

    exclude = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "node_modules" "/home/*/.cache" ];
      description = "Patterns to exclude. See restic's --exclude-file.";
    };

    server = mkOption {
      type = types.str;
      default = lib.my.nebula.hosts.jack1;
      description = "Address of the restic-server host.";
    };

    port = mkOption {
      type = types.port;
      default = lib.my.ports.ssh;
      description = "SSH port of the restic-server host.";
    };

    user = mkOption {
      type = types.str;
      default = "restic";
      description = "SSH user on the restic-server host.";
    };

    sshKeyFile = mkOption {
      type = types.str;
      description = "Runtime path of the private key whose public half is registered on the server.";
    };

    passwordFile = mkOption {
      type = types.str;
      description = "Runtime path of the repository password file.";
    };

    prepareCommand = mkOption {
      type = types.nullOr types.lines;
      default = null;
      description = "Script to run before the backup, e.g. to dump a database.";
    };

    timerConfig = mkOption {
      type = types.attrsOf utils.systemdUtils.unitOptions.unitOption;
      default = { OnCalendar = "daily"; RandomizedDelaySec = "1h"; Persistent = true; };
      description = "When to run the backup. See man systemd.timer.";
    };
  };

  assertions = [
    {
      assertion = cfg.paths != [ ];
      message = "modules.services.restic.paths must list at least one directory.";
    }
  ];

  # No pruneOpts: the server is append-only, so retention is configured there.
  services.restic.backups.${backupName} = {
    inherit (cfg) paths exclude passwordFile timerConfig;
    repository = "rclone:${config.networking.hostName}";
    extraOptions = [ "rclone.program='${sshCommand}'" ];
    initialize = true;
    backupPrepareCommand = cfg.prepareCommand;
  };

  systemd.services."restic-backups-${backupName}".serviceConfig = {
    StateDirectory = stateDir;
    StateDirectoryMode = "0700";
  };
}
