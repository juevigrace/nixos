{ ... }: {
  networking.networkmanager = {
    enable = true;
    # services/power turns Wi-Fi power save on only in power-saver.
    wifi.powersave = false;

    # Networks without IPv6 router advertisements otherwise leave the
    # connection activating for the long default RA timeout/grace period,
    # holding up NetworkManager-wait-online and network-online.target.
    connectionConfig."ipv6.ra-timeout" = 3;
  };
}
