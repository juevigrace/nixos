{
  lib,
  pkgs,
  ...
}: let
  # The XeSS plugin in Fortnite's D3D12 path segfaults on the RTX 2050
  # during startup, even when XeSS is disabled in the game settings
  # (r.XeSS.Enabled=0). Keep the plugin from loading at all.
  engineIni = pkgs.writeText "fortnite-engine.ini" ''
    [SystemSettings]
    r.XeSS.PluginEnabled=0
    r.XeSS.Enabled=0

    [ConsoleVariables]
    r.XeSS.PluginEnabled=0
    r.XeSS.Enabled=0
  '';

  configDir = ".local/share/com.epicgames.eglv2/compat/compatdata/Fortnite/pfx/drive_c/users/steamuser/AppData/Local/FortniteGame/Saved/Config/WindowsClient";
in {
  home.activation.fortnite-disable-xess = lib.hm.dag.entryAfter ["writeBoundary"] ''
    ${pkgs.coreutils}/bin/install -Dm644 ${engineIni} "$HOME/${configDir}/Engine.ini"
  '';
}
