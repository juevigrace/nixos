{ ... }: {
  networking.networkmanager = {
    enable = true;
    # services/power turns Wi-Fi power save on only in power-saver.
    wifi.powersave = false;
  };
}
