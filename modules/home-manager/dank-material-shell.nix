{ inputs, pkgs, ... }: {
  imports = [ inputs.dms.homeModules.dank-material-shell ];

  programs.dank-material-shell = {
    enable = true;
    # Mango starts DMS through autostart_sh; do not start a second service.
    systemd.enable = false;

    # dms stable pins dux-qt-runtime 0.4.88, which is not in the Dux binary
    # cache. Use the newer 0.4.90 runtime from the greeter input instead; it
    # is cached at https://nix-cache.duxlabs.dev.
    duxQtRuntime.package =
      inputs.dank-greeter.inputs.dux-qt-runtime.packages.${pkgs.stdenv.hostPlatform.system}.dux-qt-runtime;

    # Keep the complete current settings (including configVersion 18 and the
    # layout widget) as version-controlled input. Home Manager generates the
    # managed settings.json from this attribute set.
    settings =
      builtins.fromJSON (
        builtins.readFile ../../config/dank-material-shell/settings.json
      );
  };
}
