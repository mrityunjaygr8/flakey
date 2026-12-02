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
# MagicDNS / split DNS: tailscaled applies the tailnet DNS config by writing
# through resolvconf. That path is already in place here, so nothing extra is
# needed: this nixpkgs defaults networking.resolvconf.enable to true, so
# /etc/resolv.conf is owned by openresolv and NetworkManager runs with
# rc-manager = "resolvconf"; services.tailscale then puts pkgs.openresolv on
# tailscaled's unit PATH. `--accept-dns` defaults to true, so a joined node
# gets `search <tailnet>.ts.net` and `nameserver 100.100.100.100` in
# /etc/resolv.conf. Check with `tailscale dns status` or `getent hosts <host>`.
#
# The wiki's systemd-resolved route is only needed if resolvconf is disabled,
# or if NetworkManager is switched to dns = "systemd-resolved":
#
#   services.resolved.enable = true;
#   networking.networkmanager.dns = "systemd-resolved";
#
# Containers pick up the host resolv.conf when they are *created*, so any
# created before tailscale took over keep the old upstreams and cannot resolve
# tailnet names. Recreate them (restart is not enough). k3s CoreDNS reads the
# node resolv.conf once, so rollout-restart it after enabling tailscale.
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

    # Applied by the module's tailscaled-set oneshot on every boot, so these
    # survive a rebuild without a manual `tailscale set`. A host appends to this
    # list with `services.tailscale.extraSetFlags = lib.mkAfter [ ... ];` -- the
    # priorities have to match for list merging to happen, so do not wrap this
    # in mkDefault: a plain host definition would then discard it.
    #
    #   --accept-routes  honour subnet routes advertised by another node (arr
    #                    advertises its LAN address, see nixos/arr/default.nix)
    #   --ssh            Tailscale SSH on the tailnet IP (governed by the
    #                    tailnet SSH ACL, not services.openssh)
    extraSetFlags = ["--accept-routes" "--ssh"];
  };

  # Accept tunnel traffic. Required wherever networking.firewall.enable is
  # true; harmless on arr, which disables its firewall outright.
  networking.firewall.trustedInterfaces = [config.services.tailscale.interfaceName];
}
