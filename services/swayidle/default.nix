{
  config,
  lib,
  pkgs,
  ...
}: let
  lock = "${config.programs.swaylock.package}/bin/swaylock-themed";

  powerSaverIdle = pkgs.writeShellApplication {
    name = "power-saver-idle";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.niri
      pkgs.power-profiles-daemon
      pkgs.systemd
    ];
    text = ''
      if [ "$(powerprofilesctl get 2>/dev/null || true)" != "power-saver" ]; then
        exit 0
      fi

      case "''${1:-}" in
        lock)
          exec ${lock} -f
          ;;
        screen-off)
          exec niri msg action power-off-monitors
          ;;
        suspend)
          exec systemctl suspend
          ;;
        *)
          echo "usage: power-saver-idle {lock|screen-off|suspend}" >&2
          exit 2
          ;;
      esac
    '';
  };
in {
  services.swayidle = {
    enable = true;
    timeouts = [
      {
        timeout = 300; # 5 minutes, power-saver only
        command = "${lib.getExe powerSaverIdle} lock";
      }
      {
        timeout = 600; # 10 minutes, power-saver only
        command = "${lib.getExe powerSaverIdle} screen-off";
      }
      {
        timeout = 1200; # 20 minutes, power-saver only
        command = "${lib.getExe powerSaverIdle} suspend";
      }
      {
        timeout = 3600; # 1 hour
        command = "${lock} -f";
      }
      {
        timeout = 4500; # 1 hour 15 minutes
        command = "${pkgs.niri}/bin/niri msg action power-off-monitors";
      }
    ];
    events = {
      "before-sleep" = "${lock} -f";
    };
  };
}
