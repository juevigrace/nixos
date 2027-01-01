{lib, ...}: {
  # nsncd can stall lookups for five seconds while NSS is busy during boot
  # (for example greetd's getpwnam("greeter")), delaying the login prompt.
  # No enabled service uses systemd DynamicUser, so direct files/dns lookups
  # are sufficient; keep each hostname in /etc/hosts for name resolution.
  services.nscd.enable = false;
  system.nssModules = lib.mkForce [];
  system.nssDatabases = {
    passwd = lib.mkForce ["files"];
    group = lib.mkForce ["files"];
    shadow = lib.mkForce ["files"];
    hosts = lib.mkForce ["files" "dns"];
  };
}
