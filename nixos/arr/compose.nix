# Declarative management of the arr docker compose stack.
#
# The compose file lives in this repo and runs from the nix store, while all
# state (./config, ./data, ./cache) and the secrets in .env stay on the host in
# /home/arr/arr. `--project-directory` anchors the compose file's relative
# paths there and keeps the compose project name "arr", so existing containers
# are reconciled instead of a second stack being created.
{
  pkgs,
  lib,
  ...
}: let
  projectDir = "/home/arr/arr";

  # qBittorrent policy (excluded executables, seed limits) applied before the
  # daemon starts via the linuxserver /custom-cont-init.d hook. It is mounted
  # from the store so a change is a compose change, and `up -d` recreates the
  # container with the new script instead of keeping the old bind-mount inode.
  # writeTextFile (not writeShellScript) keeps the script's own `#!/bin/sh`:
  # the store bash in a Nix-generated shebang does not exist in the container.
  qbittorrent-init = pkgs.writeTextFile {
    name = "arr-qbittorrent-init";
    text = builtins.readFile ./compose/qbittorrent-init.sh;
    executable = true;
  };

  # The compose file is generated so the traefik dynamic config and the
  # qBittorrent policy script can be referenced by their store paths: a change
  # to either file then changes the compose config and `up -d` recreates the
  # affected container (a bind mount of /etc/... would keep the old inode and
  # silently serve the previous file).
  composeFile = pkgs.writeText "arr-docker-compose.yml" (
    lib.replaceStrings
    [
      "/etc/arr/traefik-dynamic/hook.yml"
      "/etc/arr/qbittorrent-init.sh"
    ]
    [
      "${./compose/traefik-hook.yml}"
      "${qbittorrent-init}"
    ]
    (builtins.readFile ./compose/docker-compose.yml)
  );

  # Convenience wrapper: bakes in the store path of the compose file and the
  # project directory, so `arr-compose <cmd>` behaves like the full
  # `docker compose -f ... --project-directory /home/arr/arr <cmd>` line.
  arr-compose = pkgs.writeShellApplication {
    name = "arr-compose";
    runtimeInputs = [pkgs.docker-compose];
    text = ''
      if [ "$#" -eq 0 ]; then
        set -- ps
      fi
      exec docker-compose -f ${composeFile} --project-directory ${projectDir} "$@"
    '';
  };

  media-watchdog = pkgs.writeShellScript "arr-media-watchdog" (builtins.readFile ./compose/media-watchdog.sh);
  media-hook = pkgs.writeShellScript "arr-media-hook" (builtins.readFile ./compose/media-hook.sh);

  # sha256 of the token accepted by the HTTP hook. Only the hash lives in the
  # repo; the token itself is kept in the password manager.
  hookTokenHash = "cb7abc71e028205b13ffbc1c487312c1164e72a885e061ee5ddca50f0c8241f9";
in {
  environment.systemPackages = [arr-compose];

  # Also drop it in the project directory. A root-owned symlink to the store,
  # refreshed by systemd-tmpfiles whenever the deployed wrapper changes.
  systemd.tmpfiles.rules = [
    "L+ ${projectDir}/arr-compose - - - - ${arr-compose}/bin/arr-compose"
  ];

  systemd.services.arr-compose = {
    description = "arr docker compose stack";
    wantedBy = ["multi-user.target"];
    requires = ["docker.service" "mnt-media.mount"];
    after = ["docker.service" "network-online.target" "mnt-media.mount"];
    wants = ["network-online.target"];
    # Never reconcile against an unmounted /mnt/media.
    unitConfig.RequiresMountsFor = ["/mnt/media"];
    # A rebuild that changes the compose file reconciles containers instead of
    # stopping and recreating the whole stack.
    reloadIfChanged = true;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      WorkingDirectory = projectDir;
      TimeoutStartSec = "5min";
      ExecStart = "${arr-compose}/bin/arr-compose up -d --remove-orphans";
      ExecReload = "${arr-compose}/bin/arr-compose up -d --remove-orphans";
    };
  };

  # Safety net for the case where dockerd wins the race and containers come up
  # against the directory *under* /mnt/media: detect it, capture evidence,
  # restart the affected services.
  systemd.services.arr-media-watchdog = {
    description = "arr: recover containers that lost /mnt/media";
    after = ["docker.service" "arr-compose.service"];
    requires = ["docker.service"];
    environment.ARR_COMPOSE = "${arr-compose}/bin/arr-compose";
    path = [
      pkgs.coreutils
      pkgs.docker
      pkgs.findutils
      pkgs.gawk
      pkgs.gnugrep
      pkgs.jq
      pkgs.util-linux
    ];
    serviceConfig = {
      Type = "oneshot";
      StateDirectory = "arr-watchdog";
      ExecStart = "${media-watchdog}";
    };
  };

  systemd.timers.arr-media-watchdog = {
    wantedBy = ["timers.target"];
    timerConfig = {
      Unit = "arr-media-watchdog.service";
      OnBootSec = "90s";
      OnUnitActiveSec = "2min";
      AccuracySec = "15s";
    };
  };

  # Manual hook: hit it when playback is broken, it captures evidence first and
  # then restarts the media services. Socket-activated, so nothing runs between
  # requests.
  #   curl 'http://192.168.1.193:9199/hook?token=<token>&note=jellyfin-ipad'
  #   ...&scope=all  restarts every service instead of only the media ones.
  systemd.sockets.arr-hook = {
    wantedBy = ["sockets.target"];
    # Bind to the docker bridge gateway only: traefik (via host.docker.internal)
    # can reach it, the LAN cannot. FreeBind because the bridge may not exist
    # yet when the socket starts at boot.
    listenStreams = ["172.19.0.1:9199"];
    socketConfig = {
      Accept = true;
      FreeBind = true;
    };
  };

  systemd.services."arr-hook@" = {
    description = "arr media capture/restart hook";
    requires = ["docker.service" "arr-compose.service"];
    after = ["docker.service" "arr-compose.service"];
    environment = {
      ARR_WATCHDOG = "${media-watchdog}";
      ARR_COMPOSE = "${arr-compose}/bin/arr-compose";
      ARR_HOOK_TOKEN_HASH = hookTokenHash;
    };
    path = [
      pkgs.coreutils
      pkgs.docker
      pkgs.findutils
      pkgs.gawk
      pkgs.gnugrep
      pkgs.jq
      pkgs.util-linux
    ];
    serviceConfig = {
      Type = "oneshot";
      StandardInput = "socket";
      StandardOutput = "socket";
      # stderr must NOT inherit stdout, otherwise log lines end up in the HTTP
      # connection and the client sees "HTTP/0.9".
      StandardError = "journal";
      ExecStart = "${media-hook}";
      TimeoutStartSec = "180s";
    };
  };
}
