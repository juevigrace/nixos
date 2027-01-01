{
  config,
  lib,
  pkgs,
  ...
}: let
  # The unstable nvidia-x11 package ships a malformed nvidia-smi binary on
  # Linux 7.3 (its ELF dynamic section is mapped read-only, so ld-linux
  # segfaults before it can talk to the driver). The stable 595.71.05 binary
  # works when paired with the matching 595.104.02 NVML userspace library.
  # Keep the rest of the NVIDIA stack on the kernel package set; this wrapper
  # only replaces the monitoring tool.
  unstableNvidia = config.boot.kernelPackages.nvidiaPackages.stable;
  stableNvidiaSmi = pkgs.linuxPackages_latest.nvidiaPackages.stable.bin;
  nvidiaSmi = pkgs.writeShellScriptBin "nvidia-smi" ''
    export LD_LIBRARY_PATH="${unstableNvidia}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    exec "${stableNvidiaSmi}/bin/nvidia-smi" "$@"
  '';
in {
  imports = [./graphics.nix];

  environment.systemPackages = [(lib.hiPrio nvidiaSmi)];

  # hardware.nvidia.open adds nvidia_uvm to boot.kernelModules, which makes
  # systemd-modules-load wait for the whole NVIDIA stack (~4s) during sysinit
  # before networking, greetd, and the rest of early userspace can start.
  # Only nvidia_uvm (CUDA unified memory) is deferred; display modules still
  # load early. Load it asynchronously after udev instead.
  environment.etc."modules-load.d/nixos.conf".source = lib.mkForce (
    pkgs.writeText "nixos.conf" ''
      ${lib.concatStringsSep "\n" (builtins.filter (m: m != "nvidia_uvm") config.boot.kernelModules)}
    ''
  );

  systemd.services.nvidia-uvm = {
    description = "Load the NVIDIA UVM kernel module";
    after = ["systemd-udevd.service"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.kmod}/bin/modprobe nvidia_uvm";
    };
  };

  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;
    open = true;
    nvidiaSettings = true;

    # Optionally, you may need to select the appropriate driver version for your specific GPU.
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  services.xserver.videoDrivers = ["nvidia"];
}
