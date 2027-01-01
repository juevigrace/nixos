# CachyOS EAC kernel on tear and laila

This branch adds an opt-in NixOS specialisation that boots the
CachyOS-signed Easy Anti-Cheat kernel. It is used only for games that require
EAC Linux v2 (currently Fortnite). Normal boots keep Limine and the normal
NixOS kernel.

Read the whole file before changing firmware settings. Secure Boot key changes
can leave a machine unbootable if the boot chain is not set up correctly.

## What the branch changes

- Adds `github:xddxdd/nix-cachyos-kernel` as a flake input. It provides the
  prebuilt, CachyOS-signed `linux-cachyos-eac`, matching signed NVIDIA
  modules/userspace, the CachyOS-signed systemd-boot, and the CachyOS EAC CA.
- Adds `modules/nixos/cachyos-eac.nix`, enabled for both hosts. It creates the
  `eac` specialisation, writes its kernel/initrd and systemd-boot entry to the
  ESP, creates a separate **CachyOS EAC** firmware entry, and installs
  `eac-boot`.
- Adds `modules/nixos/firmware.nix`, which enables `fwupd` and provides the
  `firmware-update` command.
- Does **not** enroll Secure Boot keys automatically and does **not** enable
  Secure Boot for you.

## Firmware settings checklist (both hosts)

Use the firmware setup key for the machine (often `F2`, `F10`, `Del`, or
`Esc`). Menu names differ by vendor; look for these features:

| Setting | Required value | Notes |
| --- | --- | --- |
| Boot mode | **UEFI only** | Disable CSM/Legacy/BIOS boot. |
| Secure Boot | **Enabled** | Enable only after the key enrollment below. |
| TPM | **TPM 2.0 enabled** | Intel: `PTT`/`Platform Trust Technology`. AMD: `fTPM`/`Firmware TPM`. A discrete TPM also works. |
| IOMMU | **Enabled** | Intel: `VT-d`/`Directed I/O`. AMD: `IOMMU`/`AMD-Vi`. |
| Virtualization | **Enabled** | Intel `VT-x`, AMD `SVM`/`AMD-V`. Not strictly EAC, but useful. |

### tear (desktop, AMD)

- Enable **AMD-Vi / IOMMU**.
- Enable **AMD fTPM** (or the discrete TPM if present).
- Enable **Secure Boot** after enrollment.
- Disable **CSM/Legacy Boot**.

### laila (HP EliteBook 650 G10, Intel)

- `F10` enters BIOS setup.
- **Security → Secure Boot**: configure/enable it after enrollment.
- **Security → TPM / PTT**: enable **Intel PTT** (TPM 2.0).
- **System Options → Virtualization Technology (VTx)** and **VT-d**: enable
  both.
- **Boot Options → UEFI Boot**: enable UEFI, disable Legacy/CSM.

### Verify from NixOS

```sh
# Secure Boot state
mokutil --sb-state

# TPM 2.0 present
test -e /sys/class/tpm/tpm0 && cat /sys/class/tpm/tpm0/tpm_version_major

# IOMMU active (look for DMAR or AMD-Vi)
sudo dmesg | grep -iE 'DMAR|AMD-Vi|IOMMU enabled'

# UEFI boot
test -d /sys/firmware/efi && echo UEFI
```

## Secure Boot key enrollment

**Back up first.** Export the current firmware keys if the board supports it,
and keep any BitLocker recovery key or LUKS passphrase available. Changing the
Secure Boot database changes what the TPM measures, so a TPM-bound disk may ask
for its recovery secret.

The module copies the CachyOS EAC CA into sbctl's custom database directory at
activation:

```text
/var/lib/sbctl/keys/custom/db/cachyos-eac-ca.der
```

After rebuilding once, enroll the keys.

### If you do not use Secure Boot yet

1. Enter firmware **Setup Mode** (the option is usually under Secure Boot or
   Key Management). Secure Boot can stay disabled for now.
2. Create your own keys if you do not have them:

   ```sh
   sudo sbctl create-keys
   ```

3. Enroll Microsoft's keys, the firmware's built-in keys, and the custom
   CachyOS CA:

   ```sh
   sudo sbctl enroll-keys --microsoft --firmware-builtin --custom
   ```

   If the board rejects `--firmware-builtin`, try again without it:

   ```sh
   sudo sbctl enroll-keys --microsoft --custom
   ```

4. Sign Limine with your own key by adding this to the host configuration, then
   rebuild:

   ```nix
   boot.loader.limine.secureBoot.enable = true;
   ```

   The Limine installer signs Limine at install time. It does **not** sign the
   CachyOS EAC kernel or its systemd-boot; those must stay CachyOS-signed.

5. Return to firmware setup, enable **Secure Boot**, and boot normally.

### If you already use Secure Boot with sbctl

Enroll the CachyOS CA without replacing the existing keys:

```sh
sudo sbctl enroll-keys --append --partial db --custom --ignore-immutable
```

Then verify that the custom CA is listed:

```sh
sudo sbctl list-enrolled-keys
```

Do not re-sign the CachyOS EAC kernel or the CachyOS-signed systemd-boot with
`sbctl`. If `sbctl verify` complains about them, leave them alone.

## Booting the EAC kernel

Normal boot: **Limine + normal NixOS kernel**.

For one gaming boot:

```sh
eac-boot
```

The command verifies the CachyOS signatures, sets `BootNext` to the
**CachyOS EAC** firmware entry, and reboots. The CachyOS-signed systemd-boot
then starts the `eac` specialisation. A normal reboot afterwards returns to
Limine and the normal kernel.

If the EAC entry is missing, `eac-boot` tries to recreate it. You can also run
the helper manually:

```sh
sudo cachyos-eac-entry
```

After `nixos-rebuild boot`, the entry is refreshed on the next normal boot by
`cachyos-eac-entry.service`.

## Firmware updates

`fwupd` is enabled on both hosts. Check and apply updates with:

```sh
firmware-update check
firmware-update update
```

`check` refreshes the metadata, lists devices, and reports whether updates are
available. `update` applies them; some updates require a reboot. `fwupdmgr` is
also available directly if you need a specific device or `--json`.

## Notes and troubleshooting

- **Secure Boot is required.** Without it, EAC Linux v2 refuses to start the
  game even if the launcher and game install correctly.
- **The EAC boot is stricter than the normal boot.** `module.sig_enforce=1` is
  active, so unsigned out-of-tree modules (for example `v4l2loopback` from OBS
  or DKMS drivers) do not load in that boot. Use the normal boot for those.
- **Do not boot the EAC kernel from Limine.** Use `eac-boot`; the firmware must
  load the CachyOS-signed systemd-boot, and the TPM measurement must include
  that chain.
- **Fortnite rendering:** use **DirectX 12**, not Performance mode. Performance
  mode has caused GPU hangs on some NVIDIA systems.
- **Fortnite XeSS crash:** on laila, `libxess.dll` crashes during D3D12 startup
  even with XeSS disabled in-game. The Epic launcher sets
  `WINEDLLOVERRIDES=libxess=d` so Wine refuses to load it and the game falls
  back to DLSS/TAA. Do not delete game files to work around this; the override
  survives Fortnite updates.
- **CA rotation:** if the CachyOS EAC CA changes, it must be enrolled again on
  both hosts. Re-run the key enrollment after updating the flake.
- **Recovery:** keep a NixOS installer USB and your Secure Boot key backup. If
  the normal boot stops working after enabling Secure Boot, boot the installer,
  disable Secure Boot or restore the firmware keys, then fix the Limine signing
  configuration.
