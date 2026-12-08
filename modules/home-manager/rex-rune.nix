# Rex Rune client preferences for the desktop account.
{
  inputs,
  pkgs,
  lib,
  ...
}: {
  imports = [inputs.rex.homeManagerModules.default];

  home.packages = [
    inputs.rex-rune.packages.${pkgs.stdenv.hostPlatform.system}.rex-rune
  ];

  # Client-side keymap layer, above the server's init.lua and below shortcuts
  # recorded in Settings. Ctrl+K stays pane-focus in init.lua; these add
  # cross-host switching without shadowing it. The app never writes this file,
  # so a store symlink is safe.
  xdg.configFile."rex-rune/shortcuts.json".source = ../../config/rex-rune/shortcuts.json;

  # Rex Rune only attaches; it never starts a missing personal server. Socket
  # activation gives the first connection a server to talk to, so attaching
  # after a reboot does not require `rex ls` first. The socket is started at
  # login (and at boot with lingering), while the server itself starts lazily.
  services.rex.enable = true;

  systemd.user.sockets.rex = {
    Unit = {
      Description = "Rex Personal Server Socket";
      Documentation = ["https://superlogical.com"];
    };
    Socket = {
      ListenStream = "%t/rex/server.sock";
      SocketMode = "0600";
      DirectoryMode = "0700";
      RemoveOnStop = true;
    };
    Install.WantedBy = ["sockets.target"];
  };

  systemd.user.services.rex = {
    Unit = {
      Requires = ["rex.socket"];
      After = ["rex.socket"];
    };
    # The socket pulls the server in on first connection.
    Install.WantedBy = lib.mkForce [];
  };

  # A home-manager switch starts rex.socket. While the unmanaged server that
  # rex-rune started at login is still running, that would replace its socket
  # and let the next connection start a second server. Stop the socket again
  # until the next boot, when the unmanaged server is gone and the socket can
  # take over for good.
  home.activation.rexSocketHandoff = lib.hm.dag.entryAfter ["reloadSystemd"] ''
    if ${pkgs.procps}/bin/pgrep -u "$(id -u)" -f 'rex server run .*--exit-empty' >/dev/null 2>&1; then
      ${pkgs.systemd}/bin/systemctl --user stop rex.socket >/dev/null 2>&1 || true
    fi
  '';

  # Rex Rune writes ~/.config/rex-rune/workspace.json itself, so merge only the
  # keys this repository owns into it on each activation. Hosts, sessions,
  # window size and other app-managed state are left intact.
  home.activation.rexRuneWorkspace = lib.hm.dag.entryAfter ["writeBoundary"] ''
    cfg="$HOME/.config/rex-rune/workspace.json"
    runtime="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    mkdir -p "$(dirname "$cfg")"
    tmp="$(mktemp "$cfg.XXXXXX")"
    if [ -s "$cfg" ]; then
      ${pkgs.jq}/bin/jq \
        --slurpfile prefs ${../../config/rex-rune/preferences.json} \
        --arg agent "$runtime/gcr/ssh" \
        '. * $prefs[0] | .ssh.agent = $agent' "$cfg" > "$tmp"
    else
      ${pkgs.jq}/bin/jq -n \
        --slurpfile prefs ${../../config/rex-rune/preferences.json} \
        --arg agent "$runtime/gcr/ssh" \
        '$prefs[0] | .ssh.agent = $agent' > "$tmp"
    fi
    mv "$tmp" "$cfg"
  '';
}
