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
  # the server in, so only reload when it is already running.
  home.activation.rexConfigReload = lib.hm.dag.entryAfter ["writeBoundary"] ''
    if ${pkgs.systemd}/bin/systemctl --user is-active --quiet rex.service; then
      ${inputs.rex.packages.${pkgs.stdenv.hostPlatform.system}.rex}/bin/rex \
        --autostart=false config reload >/dev/null 2>&1 || true
    fi
  '';
}
