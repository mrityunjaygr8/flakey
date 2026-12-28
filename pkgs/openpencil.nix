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
in
  pkgs.symlinkJoin {
    inherit pname version;
    paths = [appimage desktopItem icons];
    meta = appimage.meta;
  }
