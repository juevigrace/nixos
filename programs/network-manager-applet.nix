{ pkgs, ... }: {
  # Only install nm-connection-editor, used by Waybar's network module.
  # Do not start nm-applet: its tray icon would duplicate the Waybar module.
  home.packages = [ pkgs.networkmanagerapplet ];

  xdg.configFile."autostart/nm-applet.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=NetworkManager Applet
    Exec=nm-applet
    Hidden=true
  '';
}
