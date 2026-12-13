{...}: {
  # Host-only configuration for tear (desktop).
  # Shared system configuration lives in modules/nixos/; shared hardware
  # modules live in hosts/hardware/.
  imports = [
    ./hardware-configuration.nix
    ../hardware/bluetooth.nix
    ../hardware/nvidia.nix
    ../../modules/nixos
    ../../users/juevigrace
  ];

  networking.hostName = "tear";

  # Dedicated 1 TB SATA SSD: Windows was removed and the freed space is
  # part of the same Btrfs filesystem as the original storage partition
  # (devices /dev/sda1 and /dev/sda5).
  fileSystems."/mnt/storage" = {
    device = "/dev/disk/by-uuid/8c392497-addf-46e4-bb11-7588b7ca4ce1";
    fsType = "btrfs";
    options = ["subvol=@storage" "compress=zstd:3" "noatime"];
  };
}
