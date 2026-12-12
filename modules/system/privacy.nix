{ config, ... }:
let
  # DNS over TLS. Mullvad's "adblock" resolver refuses known ad and tracker domains, so it filters
  # every app on the system, not just the browser. For a plain resolver use e.g. "9.9.9.9#dns.quad9.net".
  dnsServers = [
    "194.242.2.3#adblock.dns.mullvad.net"
    "2a07:e340::3#adblock.dns.mullvad.net"
  ];

  # only used when the servers above cannot be reached
  fallbackServers = [
    "9.9.9.9#dns.quad9.net"
    "149.112.112.112#dns.quad9.net"
  ];

  # Domains that skip the adblock list and use Mullvad's plain resolver instead (subdomains included).
  # Add a domain here when an app breaks because one of its own servers is blocked.
  # roblox.com: Roblox flags clients whose telemetry is blocked, and every game join then fails a captcha
  unfilteredDomains = [
    "roblox.com"
    "rbxcdn.com"
  ];
  unfilteredServers = [
    "194.242.2.2#dns.mullvad.net"
    "2a07:e340::2#dns.mullvad.net"
  ];

  delegateFile = "systemd/dns-delegate.d/unfiltered.dns-delegate";
in
{
  networking.networkmanager.dns = "systemd-resolved";

  # Do not use the DNS server the router hands out (DHCP). Without this the router's server wins on
  # Wi-Fi and the Mullvad ones below are only a fallback. A network with a sign-in page (hotel, cafe)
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
      DNSSEC = "false"; # Mullvad validates; checking again locally trips over blocked domains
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
