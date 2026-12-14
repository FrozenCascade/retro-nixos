{ pkgs, lib, ... }:

# Lets chosen programs skip the VPN while everything else keeps using it.
#   vpn-bypass <command>     runs that command outside the VPN, e.g. `vpn-bypass vesktop`
#   bypassVpn = true;        on an app in settings.nix (`apps`): its launcher entry starts it that way
# How it works: vpn-bypass starts the command with the extra group `vpnbypass` (vpn-bypass.c). The firewall
# marks traffic from any process in that group, a routing rule sends marked traffic through the normal
# connection (not the VPN tunnel), and NAT gives it the Wi-Fi's address.
# Your user is NOT a member of the group (that would put every program outside the VPN); only vpn-bypass adds it.
# The main group stays yours on purpose: with a different main group, the desktop portal refuses the app
# (no screen sharing, no file pickers).
# Works for programs installed through Nix, not Flatpak apps (their sandbox does not pass the group on).
# Programs that are already open keep their old connection, so restart them. To check it works:
#   curl -s https://ifconfig.me ; vpn-bypass curl -s https://ifconfig.me     (two different addresses with the VPN on)
let
  flatpakIds = [ "dev.vencord.Vesktop" "org.vinegarhq.Sober" ]; # Flatpak apps that skip the VPN, by Flathub ID (`flatpak list`)
  pollSeconds = "0.5"; # how soon a newly started app is noticed
  mark = "0x4e47"; # any number the VPN does not use
  ip = "${pkgs.iproute2}/bin/ip";

  helper = pkgs.runCommandCC "vpn-bypass" { } ''
    mkdir -p $out/bin
    $CC -O2 -Wall -o $out/bin/vpn-bypass ${./vpn-bypass.c}
  '';
in
{
  users.groups.vpnbypass = { };

  # setuid so it can add the group, see the top of vpn-bypass.c; appears as /run/wrappers/bin/vpn-bypass
  security.wrappers.vpn-bypass = {
    source = "${helper}/bin/vpn-bypass";
    owner = "root";
    group = "root";
    setuid = true;
  };

  # replies come back on the Wi-Fi for an address that belongs to the tunnel; strict checking would drop them
  networking.firewall.checkReversePath = lib.mkDefault "loose";

  # --suppl-groups: match the group among a process's extra groups, not only its main group
  networking.firewall.extraCommands = ''
    iptables -t mangle -D OUTPUT -m owner --gid-owner vpnbypass -j MARK --set-mark ${mark} 2>/dev/null || true
    iptables -t mangle -D OUTPUT -m owner --gid-owner vpnbypass --suppl-groups -j MARK --set-mark ${mark} 2>/dev/null || true
    iptables -t mangle -A OUTPUT -m owner --gid-owner vpnbypass --suppl-groups -j MARK --set-mark ${mark}
    iptables -t nat -D POSTROUTING -m mark --mark ${mark} ! -o lo -j MASQUERADE 2>/dev/null || true
    iptables -t nat -A POSTROUTING -m mark --mark ${mark} ! -o lo -j MASQUERADE
    ${ip} rule del fwmark ${mark} lookup main pref 10 2>/dev/null || true
    ${ip} rule add fwmark ${mark} lookup main pref 10
  '';

  networking.firewall.extraStopCommands = ''
    iptables -t mangle -D OUTPUT -m owner --gid-owner vpnbypass --suppl-groups -j MARK --set-mark ${mark} 2>/dev/null || true
    iptables -t nat -D POSTROUTING -m mark --mark ${mark} ! -o lo -j MASQUERADE 2>/dev/null || true
    ${ip} rule del fwmark ${mark} lookup main pref 10 2>/dev/null || true
  '';

  # Flatpak apps run in their own systemd scope (app-flatpak-<ID>-<number>.scope) and cannot be started with a
  # changed group, so they are found by that scope instead. This service looks (every `pollSeconds`) for running
  # scopes of the apps in `flatpakIds` and keeps a small nftables table with one rule per scope that gives its
  # traffic the same mark as above. Routing and NAT are already set up for that mark, so nothing else is needed.
  # Cost: a glob and a sleep twice a second, and the table is only rewritten when an app starts or quits.
  systemd.services.vpn-bypass-flatpak = {
    description = "Send the listed Flatpak apps around the VPN";
    wantedBy = [ "multi-user.target" ];
    after = [ "firewall.service" ];
    path = [
      pkgs.nftables
      pkgs.coreutils
    ];
    serviceConfig = {
      Restart = "on-failure";
      ExecStopPost = "-${pkgs.nftables}/bin/nft delete table ip vpnbypass";
    };
    script = ''
      cgroups=/sys/fs/cgroup
      last=none
      while true; do
        rules=""
        for id in ${builtins.concatStringsSep " " flatpakIds}; do
          # level 5 = user.slice / user-N.slice / user@N.service / app.slice / the scope
          for dir in $cgroups/user.slice/user-*.slice/user@*.service/app.slice/app-flatpak-$id-*.scope; do
            [ -d "$dir" ] || continue
            rules="''${rules}$(printf 'add rule ip vpnbypass out socket cgroupv2 level 5 "%s" meta mark set ${mark}' "''${dir#$cgroups/}")"$'\n'
          done
        done
        if [ "$rules" != "$last" ]; then
          if nft -f - <<EOF
      add table ip vpnbypass
      delete table ip vpnbypass
      add table ip vpnbypass
      add chain ip vpnbypass out { type route hook output priority mangle; policy accept; }
      $rules
      EOF
          then
            last="$rules"       # a scope that vanished meanwhile makes nft refuse; the next round retries
          fi
        fi
        sleep ${pollSeconds}
      done
    '';
  };
}
