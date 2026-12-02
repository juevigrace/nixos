{ pkgs, ... }: {
  # Spotify desktop client (unfree).
  #
  # Keep this on stable. The unstable wrapper exports its newer glib through
  # LD_LIBRARY_PATH, which Zen inherits when Spotify opens the account/help
  # links and crashes with a GLIBC version error.
  home.packages = [ pkgs.spotify ];
}
