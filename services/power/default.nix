{ lib, pkgs, ... }: let
  wifiPowersave = pkgs.writeShellApplication {
    name = "power-profile-wifi";
    runtimeInputs = [
      pkgs.iw
      pkgs.power-profiles-daemon
    ];
    text = ''
      mode=off
      if [ "$(powerprofilesctl get 2>/dev/null || true)" = "power-saver" ]; then
        mode=on
      fi

      for net in /sys/class/net/*; do
        iface="''${net##*/}"
        if [ -d "$net/wireless" ]; then
          iw dev "$iface" set power_save "$mode" >/dev/null 2>&1 || true
        fi
      done
    '';
  };
in {
  services.power-profiles-daemon.enable = true;

  # Wi-Fi power save follows the PPD profile and is only enabled while
  # power-saver is selected.
  systemd.services.power-profile-wifi = {
    description = "Apply power-saver Wi-Fi power save setting";
    after = ["power-profiles-daemon.service"];
    # PPD is itself ordered after multi-user.target. Pulling this service in
    # from multi-user.target while ordering it after PPD creates an ordering
    # cycle, so start it alongside PPD at graphical.target instead.
    wantedBy = ["graphical.target"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = lib.getExe wifiPowersave;
    };
  };

  # PPD rewrites this file whenever the selected profile changes.
  systemd.paths.power-profile-wifi = {
    unitConfig.Description = "Watch the PPD profile for power-saver changes";
    wantedBy = ["multi-user.target"];
    pathConfig = {
      PathChanged = "/var/lib/power-profiles-daemon/state.ini";
      Unit = "power-profile-wifi.service";
    };
  };

  # Re-apply Wi-Fi power save after NetworkManager activates an interface,
  # because NM owns the connection default and resets it on connect.
  networking.networkmanager.dispatcherScripts = [
    {
      source = pkgs.writeShellScript "90-power-profile-wifi" ''
        if [ "$2" = "up" ]; then
          ${lib.getExe wifiPowersave} || true
        fi
      '';
    }
  ];
}
