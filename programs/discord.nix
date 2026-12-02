{pkgs, ...}: let
  # Discord 1.0.171 removed the legacy module updater. It only loads the
  # native modules from a local path when build_info.json sets disableUpdater
  # and localModulesRoot; otherwise it exits with
  # "Cannot find module 'discord_desktop_core'".
  # See https://github.com/NixOS/nixpkgs/issues/587050
  discord = pkgs.unstable.discord.override {
    unwrappedDiscord = pkgs.unstable.discord.unwrappedDiscord.overrideAttrs (old: {
      nativeBuildInputs = old.nativeBuildInputs ++ [pkgs.jq];
      postInstall =
        (old.postInstall or "")
        + ''
          for app in $out/opt/*/; do
            jq --arg root "''${app}modules" \
              '. + { disableUpdater: true, localModulesRoot: $root }' \
              "$app/resources/build_info.json" > build_info.json
            install -m444 build_info.json "$app/resources/build_info.json"
          done
        '';
    });
  };
in {
  # Discord desktop client (unfree).
  home.packages = [discord];
}
