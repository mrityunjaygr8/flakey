{
  appimageTools,
  fetchurl,
  lib,
  ...
}:
appimageTools.wrapType2 rec {
  pname = "openpencil";
  version = "0.19.0";

  src = fetchurl {
    url = "https://github.com/open-pencil/open-pencil/releases/download/v${version}/OpenPencil_${version}_amd64.AppImage";
    hash = "sha256-qVL48ST6/r1V6z+bT3I+5dfYL94fw2xziuTyyhnHf38=";
  };

  meta = {
    description = "Open-source AI-native design editor";
    homepage = "https://openpencil.dev";
    license = lib.licenses.mit;
    mainProgram = "openpencil";
    platforms = ["x86_64-linux"];
  };
}
