# Rex Rune client preferences for the desktop account.
{
  inputs,
  pkgs,
  lib,
  ...
}: {
  home.packages = [
    inputs.rex-rune.packages.${pkgs.stdenv.hostPlatform.system}.rex-rune
  ];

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
