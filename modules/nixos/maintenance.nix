{...}: {
  # Shared upkeep for both hosts: keep the Nix store, journal, and crash
  # dumps from growing without bound.

  # Every week, drop system generations older than 14 days and then
  # garbage-collect every store path nothing references anymore.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # Hard-link duplicate files in the store as they are added, and run the
  # optimiser on a timer so existing duplicates get deduplicated too.
  nix.settings.auto-optimise-store = true;
  nix.optimise.automatic = true;

  # Cap the persistent journal; without a limit it grows until the disk fills.
  services.journald.extraConfig = "SystemMaxUse=1G";

  # Cap stored crash dumps; one game crash previously left a 2.3 GB core file.
  systemd.coredump.settings.Coredump.MaxUse = "500M";
}
