{
  inputs,
  pkgs,
  ...
}: {
  imports = [inputs.hex.homeManagerModules.hex];

  # Use nixpkgs' anomaly-hex (cached on cache.nixos.org) rather than the
  # upstream flake's source build, which would recompile on every input bump.
  programs.hex = {
    enable = true;
    package = pkgs.anomaly-hex;
    autostart = true;
    # Mango starts/stops this target, not the default graphical-session.target.
    systemdTarget = "mango-session.target";
  };
}
