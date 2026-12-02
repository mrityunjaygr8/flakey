# Tailscale mesh VPN, shared by every host in this flake.
#
# Firewall backend: this flake leaves networking.nftables at its default
# (false), and pkgs.iptables is iptables-nftables-compat, so tailscaled's rules
# end up in nftables kernel tables through the iptables frontend, exactly like
# Docker's and k3s's rules do. Do not copy the wiki's
# `TS_DEBUG_FIREWALL_MODE=nftables` snippet: the nixpkgs wrapper only puts
# `iptables` on tailscaled's PATH, so forcing nft mode fails with
#
#   exec: "nft": executable file not found in $PATH
#
# unless you also add pkgs.nftables to the unit's path. Staying on the default
# iptables frontend keeps tailscaled consistent with the firewall, dockerd and
# k3s, which all write the same tables here.
#
# Reverse path filtering needs no override: this nixpkgs already defaults
# networking.firewall.checkReversePath to "loose", and services.tailscale
# forces "loose" again for exit-node/subnet-route consumers.
#
# MagicDNS / split DNS: `--accept-dns` only works when /etc/resolv.conf is
# managed by resolvconf or systemd-resolved. The NetworkManager hosts
# (kharkanas, arr) would need
#
#   services.resolved.enable = true;
#   networking.networkmanager.dns = "systemd-resolved";
#
# which is left off here because it changes system-wide name resolution.
{
  lib,
  config,
  ...
}: {
  services.tailscale = {
    enable = true;

    # "none" is enough to reach services published on this host: Tailscale
    # ingress is gated by the firewall and the tailnet ACLs, not by this
    # option. Set to "client" on hosts that consume exit nodes or advertised
    # subnet routes, and to "server" or "both" on a host that advertises
    # routes (that also turns on IPv4/IPv6 forwarding).
    useRoutingFeatures = lib.mkDefault "none";

    openFirewall = true;
  };

  # Accept tunnel traffic. Required wherever networking.firewall.enable is
  # true; harmless on arr, which disables its firewall outright.
  networking.firewall.trustedInterfaces = [config.services.tailscale.interfaceName];
}
