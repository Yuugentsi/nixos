{ ... }:

let
  dns = "quad9";

  presets = {
    cloudflare = { host = "cloudflare-dns.com";      servers = [ "1.1.1.1"      "1.0.0.1"         ]; };
    google     = { host = "dns.google";              servers = [ "8.8.8.8"      "8.8.4.4"         ]; };
    quad9      = { host = "dns.quad9.net";           servers = [ "9.9.9.9"      "149.112.112.112" ]; };
    adguard    = { host = "dns.adguard-dns.com";     servers = [ "94.140.14.14" "94.140.15.15"    ]; };
    nextdns    = { host = "dns.nextdns.io";          servers = [ "45.90.28.0"   "45.90.30.0"      ]; };
    mullvad    = { host = "dns.mullvad.net";         servers = [ "194.242.2.2"                    ]; };
    controld   = { host = "p0.freedns.controld.com"; servers = [ "76.76.2.0"    "76.76.10.0"      ]; };
  };

  withTls  = preset: map (server: "${server}#${preset.host}") preset.servers;
  primary  = presets.${dns};
  fallback = if dns == "quad9" then presets.cloudflare else presets.quad9;
in
{
  # ─── tcp ───
  boot = {
    kernelModules = [ "tcp_bbr" ];

    kernel.sysctl = {
      "net.core.default_qdisc"             = "fq";
      "net.ipv4.tcp_congestion_control"    = "bbr";
      "net.ipv4.tcp_fastopen"              = 3;
      "net.ipv4.tcp_slow_start_after_idle" = 0;
    };
  };

  # ─── dns ───
  services.resolved = {
    enable = true;

    settings.Resolve = {
      DNS                = withTls primary;
      FallbackDNS        = withTls fallback;
      Domains            = [ "~." ];
      DNSOverTLS         = "true";
      DNSSEC             = "allow-downgrade";
      Cache              = "yes";
      CacheFromLocalhost = "yes";
      StaleRetentionSec  = 86400;
      LLMNR              = "no";
      MulticastDNS       = "no";
    };
  };

  # ─── networking ───
  networking = {
    hostName            = "nixos";
    nftables.enable     = true;
    modemmanager.enable = false;

    networkmanager = {
      enable                  = true;
      dns                     = "systemd-resolved";
      wifi.powersave          = false;
      wifi.macAddress         = "stable";
      wifi.scanRandMacAddress = true;

      settings.connection = {
        "ipv4.ignore-auto-dns" = true;
        "ipv6.ignore-auto-dns" = true;
      };
    };

    # ntp
    timeServers = [ "162.159.200.1" "162.159.200.123" "216.239.35.0" "216.239.35.4" ];
  };

  systemd.services.NetworkManager-wait-online.enable = false;
}
