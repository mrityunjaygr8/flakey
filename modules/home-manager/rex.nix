# Rex server configuration shared by every account in this flake.
#
# The Rex server reads ~/.config/rex/init.lua, so writing it here configures
# both the per-user server that rex-rune starts and the arr server, which runs
# as the arr account. The NixOS system service gets the same file through
# services.rex.environment.REX_CONFIG (see modules/nixos/rex.nix).
{
  inputs,
  pkgs,
  lib,
  ...
}: {
  xdg.configFile."rex/init.lua".source = ../../config/rex/init.lua;

  # A running user server keeps the old keymap until it reloads. Do not start
  # one during activation: with socket activation, any connection would pull
  # the server in, so only reload when it is already running. A server started
  # by the CLI instead owns the socket directly and has no rex.socket unit.
  home.activation.rexConfigReload = lib.hm.dag.entryAfter ["writeBoundary"] ''
    sock="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/rex/server.sock"
    if ${pkgs.systemd}/bin/systemctl --user is-active --quiet rex.service; then
      reload=1
    elif ! ${pkgs.systemd}/bin/systemctl --user is-active --quiet rex.socket && [ -S "$sock" ]; then
      reload=1
    else
      reload=0
    fi
    if [ "$reload" = 1 ]; then
      ${inputs.rex.packages.${pkgs.stdenv.hostPlatform.system}.rex}/bin/rex \
        --autostart=false config reload >/dev/null 2>&1 || true
    fi
  '';
}
