{pkgs, ...}: let
  firmware-update = pkgs.writeShellApplication {
    name = "firmware-update";
    runtimeInputs = with pkgs; [
      coreutils
      fwupd
      gnugrep
      sudo
    ];
    text = ''
      if [ "$(id -u)" -ne 0 ]; then
        exec sudo "$0" "$@"
      fi

      action="''${1:-check}"

      case "$action" in
        check)
          fwupdmgr refresh --force || true
          echo
          fwupdmgr get-devices
          echo
          if fwupdmgr get-updates; then
            echo
            echo "Firmware updates are available. Run 'firmware-update update'."
          else
            echo "No firmware updates available (or the check failed)."
          fi
          ;;
        update)
          fwupdmgr refresh --force || true
          fwupdmgr update
          ;;
        devices)
          fwupdmgr get-devices
          ;;
        *)
          echo "Usage: firmware-update [check|update|devices]" >&2
          exit 1
          ;;
      esac
    '';
  };
in {
  # fwupd covers UEFI/BIOS capsules and peripheral firmware (SSDs, docks,
  # controllers). `firmware-update check` only reports; `update` applies.
  services.fwupd.enable = true;

  environment.systemPackages = [firmware-update];
}
