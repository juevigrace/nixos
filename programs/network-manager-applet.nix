{ pkgs, ... }: {
  # Only install nm-connection-editor, used by Waybar's network module.
  # Do not start nm-applet: it would add a duplicate tray icon next to the
  # Waybar module.
  home.packages = [ pkgs.networkmanagerapplet ];
}
