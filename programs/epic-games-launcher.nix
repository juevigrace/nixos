{lib, osConfig, pkgs, inputs, ...}: let
  # The official Linux launcher is packaged in nixpkgs-unstable, but that
  # package can lag behind upstream. Keep its unpacking/wrapping logic and
  # replace only the .deb source with the flake input, which always points at
  # the current build.
  upkgs = pkgs.unstable;
  epic = upkgs.epic-games-launcher;

  unwrapped = epic.unwrapped.overrideAttrs (_old: {
    version = "latest";
    # Flake file inputs are stored as "...-source", which hides the .deb
    # suffix from the dpkg unpack hook. Copy it to a name the hook recognizes.
    src = upkgs.runCommand "EpicGamesLauncher-x86_64.deb" {} ''
      cp ${inputs.epic-games-launcher} $out
    '';
  });

  # Put the launcher, Proton and the game on the NVIDIA GPU on the hybrid
  # laptop. The runtime environment passes these to child processes.
  # Laila is the hybrid Intel + NVIDIA laptop. Tear is a discrete NVIDIA
  # desktop and doesn't need any of these compatibility overrides.
  nvidiaEnv = lib.optionalAttrs (osConfig.networking.hostName == "laila") {
    __NV_PRIME_RENDER_OFFLOAD = "1";
    __NV_PRIME_RENDER_OFFLOAD_PROVIDER = "NVIDIA-G0";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    __VK_LAYER_NV_optimus = "NVIDIA_only";

    # Reduce VKD3D/DXVK pressure on the 4 GB RTX 2050. This combination is
    # used by the RTX 3050 EAC report and is not needed on Tear.
    VKD3D_CONFIG = "single_queue";
    DXVK_CONFIG = "dxvk.enableNvRawAccessChains=False";
  };

  package = upkgs.steam.buildRuntimeEnv {
    pname = "epic-games-launcher";
    version = "latest";

    # The same runtime as nixpkgs' package, plus the libraries Epic's EAC
    # installer needs. `libgcrypt` already brings libgpg-error.
    extraPkgs = pkgs: with pkgs; [
      python3
      xrandr
      gamemode
      mangohud
      SDL2
      libxcomposite
      libxxf86vm
      libgcrypt
      libgpg-error
      e2fsprogs
      gmp
    ];

    extraEnv =
      {
        # The launcher must not replace itself behind Nix's back.
        EGL_DISABLE_SELF_UPDATE = "1";
        # The runtime provides 64-bit libraries, which is all WoW64 needs.
        PROTON_USE_WOW64 = "1";
        # Let OBS's vkcapture layer see games launched through the launcher.
        # The layer is enabled by this variable and inherited by Proton and
        # the game; restart the launcher for a change to take effect.
        OBS_VKCAPTURE = "1";
      }
      // nvidiaEnv;

    # EAC's installer extracts into /tmp and calls systemd-run from outside.
    # A private /tmp makes that fail with exit code 203.
    privateTmp = false;

    runScript = "${unwrapped}/bin/EpicGamesLauncher";

    extraInstallCommands = ''
      mkdir -p $out/share
      ln -s ${unwrapped}/share/applications $out/share
      ln -s ${unwrapped}/share/icons $out/share
    '';

    meta = epic.meta;
  };
in {
  home.packages = [package];
}
