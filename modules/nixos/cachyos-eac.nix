{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  cfg = config.cachyos-eac;

  # Prebuilt packages from github:xddxdd/nix-cachyos-kernel. The overlay is
  # applied below; the flake updates its version.json daily.
  cachy = pkgs.cachyosKernels;
  eac = cachy.linuxPackages-cachyos-eac;
  signedBoot = cachy.systemd-boot-cachyos-signed;
  ca = cachy.cachyos-eac-signing-key;

  # The EAC kernel package set carries the matching CachyOS-signed NVIDIA
  # module and userspace. Keep them paired; the normal nixpkgs module is built
  # for the normal kernel and is not signed by CachyOS.
  nvidiaDriver =
    if config.hardware.nvidia.open
    then eac.nvidiaPackages.stable
    else eac.nvidiaPackages.legacy_580;
  nvidiaModule =
    if config.hardware.nvidia.open
    then nvidiaDriver.open
    else nvidiaDriver.mod;

  esp = "/boot";

  # Copy the specialisation's kernel/initrd to the ESP and write the
  # systemd-boot entry from the bootspec NixOS already generated. Running
  # this at activation and once per boot keeps it in sync without relying on
  # the specialisation's store path at evaluation time.
  writeEntry = pkgs.writeShellApplication {
    name = "cachyos-eac-entry";
    runtimeInputs = with pkgs; [
      coreutils
      jq
      gnugrep
      gnused
      efibootmgr
      util-linux
    ];
    text = ''
      set -euo pipefail
      esp=${lib.escapeShellArg esp}
      spec="''${1:-/run/current-system/specialisation/eac}"
      boot_json="$spec/boot.json"

      if [ ! -f "$boot_json" ]; then
        echo "cachyos-eac: $boot_json not found; is the eac specialisation built?" >&2
        exit 1
      fi

      kernel=$(jq -r '."org.nixos.bootspec.v1".kernel' "$boot_json")
      initrd=$(jq -r '."org.nixos.bootspec.v1".initrd' "$boot_json")
      init=$(jq -r '."org.nixos.bootspec.v1".init' "$boot_json")
      mapfile -t params < <(jq -r '."org.nixos.bootspec.v1".kernelParams[]' "$boot_json")

      install -d -m 0755 "$esp/EFI/cachyos-eac" "$esp/loader/entries"
      install -m 0644 ${signedBoot}/systemd-bootx64.efi "$esp/EFI/cachyos-eac/systemd-bootx64.efi"
      install -m 0644 "$kernel" "$esp/EFI/cachyos-eac/kernel"
      install -m 0644 "$initrd" "$esp/EFI/cachyos-eac/initrd"

      {
        echo "title NixOS (eac)"
        echo "linux /EFI/cachyos-eac/kernel"
        echo "initrd /EFI/cachyos-eac/initrd"
        printf 'options init=%s' "$init"
        printf ' %s' "''${params[@]}"
        echo
      } > "$esp/loader/entries/nixos-eac.conf"

      # The CachyOS-signed systemd-boot is only used for the EAC entry.
      printf 'default nixos-eac.conf\ntimeout 0\n' > "$esp/loader/loader.conf"

      # Keep Limine as the default. --create-only adds the entry without
      # touching BootOrder, so only eac-boot selects it via BootNext.
      if ! efibootmgr | grep -Eq '^Boot[0-9A-F]+\*? CachyOS EAC'; then
        esp_src=$(findmnt -no SOURCE "$esp")
        esp_disk="/dev/$(lsblk -no PKNAME "$esp_src")"
        esp_part=$(cat "/sys/class/block/$(basename "$esp_src")/partition")
        efibootmgr --create-only --disk "$esp_disk" --part "$esp_part" \
          --label "CachyOS EAC" --loader '\EFI\cachyos-eac\systemd-bootx64.efi'
      fi
    '';
  };

  eac-boot = pkgs.writeShellApplication {
    name = "eac-boot";
    runtimeInputs = with pkgs; [
      coreutils
      efibootmgr
      gnugrep
      gnused
      sbsigntool
      sudo
      systemd
    ];
    text = ''
      [ "$(id -u)" = 0 ] || exec sudo "$0" "$@"
      die() { echo "eac-boot: $*" >&2; exit 1; }

      if [ ! -f ${esp}/loader/entries/nixos-eac.conf ] || [ ! -f ${esp}/EFI/cachyos-eac/kernel ]; then
        ${writeEntry}/bin/cachyos-eac-entry || die "could not write the EAC boot entry"
      fi

      sbverify --cert ${ca}/cachyos-eac-ca.crt ${esp}/EFI/cachyos-eac/kernel >/dev/null 2>&1 \
        || die "the EAC kernel is not CachyOS-signed"
      sbverify --cert ${ca}/cachyos-eac-ca.crt ${esp}/EFI/cachyos-eac/systemd-bootx64.efi >/dev/null 2>&1 \
        || die "the EAC systemd-boot is not CachyOS-signed"

      num=$(efibootmgr | sed -nE 's/^Boot([0-9A-F]{4})\*? CachyOS EAC(\s.*)?$/\1/p' | head -n1)
      [ -n "$num" ] || die "firmware entry 'CachyOS EAC' is missing"

      efibootmgr --quiet --bootnext "$num" || die "could not set BootNext"
      efibootmgr | grep -qx "BootNext: $num" || die "BootNext did not stick"
      echo "Rebooting into the CachyOS EAC kernel..."
      systemctl reboot
    '';
  };
in {
  options.cachyos-eac.enable = lib.mkEnableOption "the CachyOS-signed EAC kernel and boot entry";

  config = lib.mkIf cfg.enable {
    # Epic's EAC installer writes into /usr/local/bin and
    # /usr/lib/systemd/system. NixOS normally lacks those directories.
    programs.nix-ld.enable = lib.mkDefault true;
    security.polkit.enable = lib.mkDefault true;
    systemd.tmpfiles.rules = [
      "d /usr/local/bin 0755 root root -"
      "d /usr/lib/systemd/system/sockets.target.d 0755 root root -"
    ];

    nixpkgs.overlays = [inputs.cachyos.overlays.pinned];

    # The Limine installer copies this to the ESP; writeEntry keeps it in
    # sync as well, so either bootloader install path ends up with it.
    boot.loader.limine.additionalFiles = {
      "EFI/cachyos-eac/systemd-bootx64.efi" = "${signedBoot}/systemd-bootx64.efi";
    };

    specialisation.eac.configuration = {
      boot.kernelPackages = lib.mkForce eac;
      boot.kernelPatches = lib.mkForce [];
      # Keep the CachyOS-signed NVIDIA module. Other out-of-tree modules are
      # still absent; module.sig_enforce=1 rejects anything unsigned.
      boot.extraModulePackages = lib.mkForce (
        lib.optional config.hardware.nvidia.enabled nvidiaModule
      );
      # Keep userspace and kernel module on the same CachyOS pair.
      hardware.nvidia.package = lib.mkForce nvidiaDriver;
      security.lsm = lib.mkForce ["landlock" "lockdown" "yama" "integrity" "bpf"];
      boot.kernelParams = [
        "lockdown=integrity"
        "iommu.passthrough=0"
        "intel_iommu=on"
        "module.sig_enforce=1"
        "sysctl.kernel.kexec_load_disabled=1"
      ];
      boot.kernel.sysctl."kernel.kexec_load_disabled" = 1;
    };

    # sbctl reads custom certificates from this directory. The user still has
    # to enroll them explicitly; see docs/cachyos-eac-bios.md.
    system.activationScripts.cachyos-eac-ca = ''
      install -d -m 0700 /var/lib/sbctl/keys/custom/db
      install -m 0644 ${ca}/cachyos-eac-ca.der /var/lib/sbctl/keys/custom/db/cachyos-eac-ca.der
    '';

    system.activationScripts.cachyos-eac-entry = ''
      ${writeEntry}/bin/cachyos-eac-entry || true
    '';

    systemd.services.cachyos-eac-entry = {
      description = "Write the CachyOS EAC systemd-boot entry";
      wantedBy = ["multi-user.target"];
      after = ["local-fs.target"];
      # The EAC boot is the specialisation itself and has no nested eac entry.
      unitConfig.ConditionPathExists = "/run/current-system/specialisation/eac";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${writeEntry}/bin/cachyos-eac-entry";
      };
    };

    environment.systemPackages =
      [eac-boot writeEntry]
      ++ (with pkgs; [
        efibootmgr
        mokutil
        sbctl
        sbsigntool
        tpm2-tools
      ]);
  };
}
