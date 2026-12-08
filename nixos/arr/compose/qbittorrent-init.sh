#!/bin/sh
# Declarative qBittorrent policy for the arr stack.
#
# Runs from /custom-cont-init.d on every container start, before qBittorrent.
# Keeps these policies in place across restarts and config-volume resets:
#
#   * never download files that look like Windows executables/installers
#   * stop seeding everything at completion (ratio 0) so Radarr/Sonarr can
#     import and then remove the torrent
#   * except the `audiobooks` category (Listenarr), which seeds forever
#
# Anything else in qBittorrent.conf / categories.json is left untouched.
set -eu

conf=/config/qBittorrent/qBittorrent.conf
cats=/config/qBittorrent/categories.json
patterns='*.exe, *.scr, *.com, *.pif, *.msi, *.bat, *.cmd, *.lnk, *.vbs, *.js, *.hta, *.ps1, *.reg'

mkdir -p /config/qBittorrent

# NB: keys contain literal backslashes, so they are passed through the
# environment instead of `awk -v` (which interprets backslash escapes).
has_key() { # file key
  K="$2" awk 'index($0, ENVIRON["K"] "=") == 1 { found = 1 } END { exit !found }' "$1"
}

set_key() { # file section key value
  file=$1
  section=$2
  key=$3
  value=$4
  if has_key "$file" "$key"; then
    K="$key" V="$value" awk '
      index($0, ENVIRON["K"] "=") == 1 { print ENVIRON["K"] "=" ENVIRON["V"]; next }
      { print }
    ' "$file" > "$file.tmp"
  else
    S="[$section]" K="$key" V="$value" awk '
      $0 == ENVIRON["S"] { print; print ENVIRON["K"] "=" ENVIRON["V"]; found = 1; next }
      { print }
      END { if (!found) { print ""; print ENVIRON["S"]; print ENVIRON["K"] "=" ENVIRON["V"] } }
    ' "$file" > "$file.tmp"
  fi
  cat "$file.tmp" > "$file"
  rm -f "$file.tmp"
}

if [ ! -f "$conf" ]; then
  cat > "$conf" <<EOF
[LegalNotice]
Accepted=true

[BitTorrent]
ExcludedFileNamesEnabled=true
Session\\ExcludedFileNames=$patterns
Session\\GlobalMaxRatio=0
Session\\ShareLimitAction=Stop

[Preferences]
Bittorrent\\MaxRatio=0
EOF
else
  set_key "$conf" BitTorrent ExcludedFileNamesEnabled true
  set_key "$conf" BitTorrent 'Session\ExcludedFileNames' "$patterns"
  set_key "$conf" BitTorrent 'Session\GlobalMaxRatio' 0
  set_key "$conf" BitTorrent 'Session\ShareLimitAction' Stop
  set_key "$conf" Preferences 'Bittorrent\MaxRatio' 0
fi

if [ ! -f "$cats" ]; then
  cat > "$cats" <<'EOF'
{
    "audiobooks": {
        "download_path": null,
        "inactive_seeding_time_limit": -1,
        "ratio_limit": -1,
        "save_path": "",
        "seeding_time_limit": -1,
        "share_limit_action": "Default"
    },
    "radarr": {
        "download_path": null,
        "inactive_seeding_time_limit": -2,
        "ratio_limit": -2,
        "save_path": "/data/torrent",
        "seeding_time_limit": -2,
        "share_limit_action": "Default"
    },
    "tv-sonarr": {
        "download_path": null,
        "inactive_seeding_time_limit": -2,
        "ratio_limit": -2,
        "save_path": "/data/torrent",
        "seeding_time_limit": -2,
        "share_limit_action": "Default"
    }
}
EOF
else
  awk '
    /^    "[^"]+": \{$/ {
      cat = $0
      sub(/^    "/, "", cat)
      sub(/": \{$/, "", cat)
    }
    cat == "audiobooks" {
      if ($0 ~ /^        "ratio_limit":/) { print "        \"ratio_limit\": -1,"; next }
      if ($0 ~ /^        "seeding_time_limit":/) { print "        \"seeding_time_limit\": -1,"; next }
      if ($0 ~ /^        "inactive_seeding_time_limit":/) { print "        \"inactive_seeding_time_limit\": -1,"; next }
    }
    (cat == "radarr") || (cat == "tv-sonarr") {
      if ($0 ~ /^        "ratio_limit":/) { print "        \"ratio_limit\": -2,"; next }
      if ($0 ~ /^        "seeding_time_limit":/) { print "        \"seeding_time_limit\": -2,"; next }
      if ($0 ~ /^        "inactive_seeding_time_limit":/) { print "        \"inactive_seeding_time_limit\": -2,"; next }
    }
    { print }
  ' "$cats" > "$cats.tmp"
  cat "$cats.tmp" > "$cats"
  rm -f "$cats.tmp"
fi

chown "${PUID:-1000}:${PGID:-1000}" "$conf" "$cats"
