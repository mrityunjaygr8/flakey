pkgs:
pkgs.buildNpmPackage rec {
  pname = "openpencil-mcp";
  version = "0.19.0";

  src = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@open-pencil/mcp/-/mcp-${version}.tgz";
    hash = "sha256-3NbGqn5wVt1PVGpjUOu8BZW1btT5WdDrF9nnbU6r/K4=";
  };

  postPatch = ''
    cp ${./openpencil-mcp/package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-PbxtPzKRln/H6e7/MPTyFU1okLboFpP9rbPus6DG6s4=";
  dontNpmBuild = true;

  meta = {
    description = "MCP server for OpenPencil";
    homepage = "https://openpencil.dev";
    license = pkgs.lib.licenses.mit;
    mainProgram = "openpencil-mcp";
  };
}
