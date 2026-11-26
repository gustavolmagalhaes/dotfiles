{ lib, config, inputs, secrets, user, pkgs, ... }:let

  # calendarsDir = config.my.configHome + /calendars;
  calendarAccountName = "Baikal";
  setupDav = pkgs.writeShellApplication {
    name = "setup-chroncal-dav-sync";
    runtimeInputs = [ pkgs.chroncal pkgs.coreutils ];
        text = ''
            secrets="${config.age.secrets.baikalEnvironment.path}"
            [ -r "$secrets" ] || { echo "missing $secrets" >&2; exit 0; }
            # shellcheck disable=SC1090
            . "$secrets"

            if ! chroncal acc if ! chroncal account list | grep -qF "${calendarAccountName}"; then
                CHRONCAL_PASSWORD="$CALDAV_PASSWORD" chroncal account add "${calendarAccountName}" \
                    --server "$CALDAV_URL" --username "$CALDAV_USER" --auth basic
            fi
            chroncal account calendars add "${calendarAccountName}" --all
        '';
  };

  icalSync = pkgs.writeShellApplication {
    name = "setup-ist-ical-sync";
    runtimeInputs = [ pkgs.chroncal pkgs.curl pkgs.jq pkgs.gnused pkgs.coreutils ];
    text = ''
      list="${config.age.secrets.istCalendarEnv.path}"
      [ -r "$list" ] || { echo "missing $list" >&2; exit 1; }

      tmp="$(mktemp)"
      trap 'rm -f "$tmp"' EXIT

      while IFS='|' read -r name url; do
        case "$name" in ""|"#"*) continue ;; esac
        url="$(printf '%s' "$url" | sed 's#^webcal://#https://#')"

        if ! curl -fsSL --max-time 60 "$url" -o "$tmp"; then
          echo "download failed: $name" >&2
          continue
        fi

        if ! chroncal calendar list -o json | jq -e --arg n "$name" 'any(.[]; .name == $n)' >/dev/null; then
          chroncal calendar create "$name"
        fi

        chroncal ical import "$tmp" --calendar "$name"
      done < "$list"
    '';
  };


in lib.my.mkModule { inherit config; } "apps.utils.chroncal" "chroncal" {

  home-manager.sharedModules = [
    inputs.chroncal.homeModules.default
  ];

  age.secrets = {
    baikalEnvironment = {
      file = secrets.baikalEnvironment;
      owner = "${user}";
    };
    istCalendarEnv = {
      file = secrets.istCalendarEnv;
      owner = "${user}";
    };
  };

  hm.systemd.user.services.chroncal-account-setup = {
      Unit = {
        Description = "Ensure the chroncal CalDAV account and calendars exist";
        After = [ "agenix.service" "graphical-session.target" ];
        Wants = [ "agenix.service" ];
      };
      Service = {
        Type = "oneshot";
        ExecStart = lib.getExe setupDav;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

  hm.systemd.user.services.chroncal-ical-sync = {
      Unit = {
        Description = "Download subscribed iCal feeds into chroncal";
        After = [ "agenix.service" "network-online.target" ];
        Wants = [ "agenix.service" ];
      };
      Service = {
        Type = "oneshot";
        ExecStart = lib.getExe icalSync;
      };
    };

  hm.systemd.user.timers.chroncal-ical-sync = {
      Unit.Description = "Refresh iCal feeds every 30 minutes";
      Timer = { OnCalendar = "*:0/30"; Persistent = true; };
      Install.WantedBy = [ "timers.target" ];
    };

  hm.programs = {
    chroncal = {
      enable = true;
      settings = {
        product_id = "-//example//chroncal//EN";
        ui = {
          theme = "default";
          week_start = "monday";
        };
        soft_delete.purge_days = 30;
        sync = {
          interval = "15m";
          conflict_strategy = "prompt";
        };
      };
    };
  };
}
