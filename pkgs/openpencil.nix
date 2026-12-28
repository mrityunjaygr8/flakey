pkgs: let
  pname = "openpencil";
  version = "0.19.0";

  src = pkgs.fetchurl {
    url = "https://github.com/open-pencil/open-pencil/releases/download/v${version}/OpenPencil_${version}_amd64.AppImage";
    hash = "sha256-qVL48ST6/r1V6z+bT3I+5dfYL94fw2xziuTyyhnHf38=";
  };

  appimage = pkgs.appimageTools.wrapType2 {
    inherit pname version src;

    meta = {
      description = "Open-source AI-native design editor";
      homepage = "https://openpencil.dev";
      license = pkgs.lib.licenses.mit;
      mainProgram = "openpencil";
      platforms = ["x86_64-linux"];
    };
  };

  extracted = pkgs.appimageTools.extract {inherit pname version src;};

  desktopItem = pkgs.makeDesktopItem {
    name = pname;
    desktopName = "OpenPencil";
    comment = "Open-source AI-native design editor";
    exec = "openpencil %U";
    icon = pname;
    terminal = false;
    categories = ["Graphics"];
    startupWMClass = "OpenPencil";
    mimeTypes = [
      "application/x-pencil-pen"
      "application/x-sketch"
      "application/x-figma"
      "application/x-figjam"
      "application/x-figma-slides"
      "application/vnd.jgraph.mxfile"
      "text/vnd.mermaid"
      "x-scheme-handler/openpencil"
    ];
  };

  icons = pkgs.runCommand "openpencil-icons" {} ''
    for size in 32x32 128x128 256x256@2; do
      install -Dm644 "${extracted}/usr/share/icons/hicolor/$size/apps/OpenPencil.png" \
        "$out/share/icons/hicolor/$size/apps/openpencil.png"
    done
  '';

  launcher = pkgs.writeShellApplication {
    name = "openpencil";
    runtimeInputs = [pkgs.coreutils pkgs.gnugrep pkgs.procps];
    text = ''
      # OpenPencil keeps its hidden permission WebView after the main window closes, so the
      # windowless process holds the single-instance lock and later launches never open a window.
      # If a previous process has no Mango window, terminate it before starting a fresh one.
      mmsg=""
      if command -v mmsg >/dev/null 2>&1; then
        mmsg="$(command -v mmsg)"
      elif [ -x /run/current-system/sw/bin/mmsg ]; then
        mmsg="/run/current-system/sw/bin/mmsg"
      fi
      if [ -n "$mmsg" ]; then
        clients="$("$mmsg" get all-clients 2>/dev/null || true)"
        stale=()
        for pid in $(pgrep -x OpenPencil 2>/dev/null || true); do
          if ! grep -q "\"pid\":''${pid}[,}]" <<<"$clients"; then
            stale+=("$pid")
          fi
        done
        if [ "''${#stale[@]}" -gt 0 ]; then
          kill "''${stale[@]}" 2>/dev/null || true
          for _ in $(seq 1 25); do
            alive=0
            for pid in "''${stale[@]}"; do
              if kill -0 "$pid" 2>/dev/null; then
                alive=1
              fi
            done
            [ "$alive" -eq 0 ] && break
            sleep 0.2
          done
          for pid in "''${stale[@]}"; do
            kill -9 "$pid" 2>/dev/null || true
          done
        fi
      fi
      # Do not load host GIO modules into the AppImage's bundled GTK stack.
      unset GIO_EXTRA_MODULES
      exec ${appimage}/bin/openpencil "$@"
    '';
  };
in
  pkgs.symlinkJoin {
    inherit pname version;
    paths = [appimage desktopItem icons];
    postBuild = ''
      rm -f "$out/bin/openpencil"
      ln -s ${launcher}/bin/openpencil "$out/bin/openpencil"
    '';
    meta = appimage.meta;
  }
