{ config, ... }:
let
  # DNS over TLS. AdGuard DNS refuses known ad and tracker domains, so it filters every app on the
  # system, not just the browser. For a plain resolver use e.g. "9.9.9.9#dns.quad9.net".
  # Mullvad's adblock resolver ("194.242.2.3#adblock.dns.mullvad.net") did the same job, but it never answered
  # from this network, so lookups hung. Swap it back in here if that changes.
  dnsServers = [
    "94.140.14.14#dns.adguard-dns.com"
    "94.140.15.15#dns.adguard-dns.com"
    "2a10:50c0::ad1:ff#dns.adguard-dns.com"
    "2a10:50c0::ad2:ff#dns.adguard-dns.com"
  ];

  # only used when the servers above cannot be reached
  fallbackServers = [
    "9.9.9.9#dns.quad9.net"
    "149.112.112.112#dns.quad9.net"
  ];

  # Domains that skip the adblock list and use AdGuard's non-filtering resolver instead (subdomains included).
  # Add a domain here when an app breaks because one of its own servers is blocked.
  # roblox.com: Roblox flags clients whose telemetry is blocked, and every game join then fails a captcha
  unfilteredDomains = [
    "roblox.com"
    "rbxcdn.com"
  ];
  unfilteredServers = [
    "94.140.14.140#unfiltered.adguard-dns.com"
    "94.140.14.141#unfiltered.adguard-dns.com"
    "2a10:50c0::1:ff#unfiltered.adguard-dns.com"
    "2a10:50c0::2:ff#unfiltered.adguard-dns.com"
  ];

  delegateFile = "systemd/dns-delegate.d/unfiltered.dns-delegate";
in
{
  networking.networkmanager.dns = "systemd-resolved";

  # Do not use the DNS server the router hands out (DHCP). Without this the router's server wins on
  # Wi-Fi and the ones below are only a fallback. A network with a sign-in page (hotel, cafe)
  # may need this switched off for a moment.
  networking.networkmanager.connectionConfig = {
    "ipv4.ignore-auto-dns" = true;
    "ipv6.ignore-auto-dns" = true;
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNS = dnsServers;
      FallbackDNS = fallbackServers;
      # "opportunistic" on purpose: the Proton VPN's own DNS inside the tunnel does not speak TLS,
      # and a strict setting would break name lookups whenever the VPN is on
      DNSOverTLS = "opportunistic";
      DNSSEC = "false"; # the upstream resolver validates; checking again locally trips over blocked domains
      Domains = [ "~." ]; # use the servers above for everything, not the router's DNS from DHCP
      LLMNR = "false"; # legacy name broadcast: leaks your hostname and is easy to spoof
      MulticastDNS = "false"; # the same for mDNS; set "true" if you need .local printers or devices
    };
  };

  # A DNS delegate (systemd 258+, `man systemd.dns-delegate`): lookups for `unfilteredDomains` go only to
  # `unfilteredServers`, everything else keeps the adblock servers above. No extra service runs for this.
  environment.etc.${delegateFile}.text = ''
    [Delegate]
    DNS=${builtins.concatStringsSep " " unfilteredServers}
    Domains=${builtins.concatStringsSep " " unfilteredDomains}
  '';
  # resolved only reads the file at start, so restart it whenever the file changes
  systemd.services.systemd-resolved.restartTriggers = [ config.environment.etc.${delegateFile}.source ];

  # A different hardware address per network instead of your real one (stable = the same one every time
  # you return to the same network, so hotspots and routers still recognise you)
  networking.networkmanager.wifi.macAddress = "stable";
  networking.networkmanager.wifi.scanRandMacAddress = true;
  networking.networkmanager.ethernet.macAddress = "stable";

  # Nothing is open to the network unless a module opens it; also stay silent to pings
  networking.firewall = {
    enable = true;
    allowPing = false;
  };
}
