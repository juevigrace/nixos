{lib, osConfig, pkgs, inputs, ...}: let
  # Official native Linux launcher from Hy4ri's flake. Its multi-arch FHS
  # runtime already provides the 32-bit and 64-bit libraries GE-Proton needs,
  # the EAC libraries, a non-private /tmp, and disables self-updates.
  epic = inputs.epic-games-launcher.packages.${pkgs.stdenv.hostPlatform.system}.epic-games-launcher;

  # Put the launcher, Proton and the game on the NVIDIA GPU on the hybrid
  # laptop. Laila is the hybrid Intel + NVIDIA laptop; Tear is a discrete
  # NVIDIA desktop and doesn't need any of these compatibility overrides.
  nvidiaEnv = lib.optionalAttrs (osConfig.networking.hostName == "laila") {
    __NV_PRIME_RENDER_OFFLOAD = "1";
    __NV_PRIME_RENDER_OFFLOAD_PROVIDER = "NVIDIA-G0";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    __VK_LAYER_NV_optimus = "NVIDIA_only";

    # Reduce VKD3D/DXVK pressure on the 4 GB RTX 2050. This combination is
    # used by the RTX 3050 EAC report and is not needed on Tear.
    VKD3D_CONFIG = "single_queue";
    DXVK_CONFIG = "dxvk.enableNvRawAccessChains=False";

    # Fortnite's XeSS plugin segfaults while initializing libxess.dll on
    # D3D12 even when XeSS is disabled in-game. Refuse to load the DLL so
    # the plugin reports XeSS as unsupported and the game uses DLSS/TAA.
    WINEDLLOVERRIDES = "libxess=d";
  };

  package = epic.override {
    # Hy4ri's FHS already ships libgcrypt, libgpg-error, gamemode, SDL2,
    # python3, xrandr and the X11 libraries. Keep only the extras the old
    # wrapper added for Epic's EAC installer and the MangoHud overlay.
    extraPkgs = p: with p; [
      e2fsprogs
      gmp
      mangohud
    ];

    extraProfile = ''
      # Let OBS's vkcapture layer see games launched through the launcher.
      # The layer is enabled by this variable and inherited by Proton and
      # the game; restart the launcher for a change to take effect.
      export OBS_VKCAPTURE=1
      ${lib.concatStringsSep "\n" (
        lib.mapAttrsToList (name: value: "export ${name}=${lib.escapeShellArg value}") nvidiaEnv
      )}
    '';
  };
in {
  home.packages = [package];
}
