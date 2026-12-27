# This is your home-manager configuration file
# Use this to configure your home environment (it replaces ~/.config/nixpkgs/home.nix)
{
  inputs,
  outputs,
  lib,
  config,
  pkgs,
  ...
}: {
  imports = [
    ./shell-stuff
    ../../modules/home-manager/rex.nix
  ];
  home.packages = with pkgs; [
    python3
  ];

  # Let standalone home-manager switches use the same binary caches as the
  # NixOS configuration, before the next system switch has installed them in
  # /etc/nix/nix.conf.
  nix = {
    package = pkgs.nix;
    settings = {
      extra-substituters = [
        "https://rex-rune.cachix.org"
        "https://nix-cache.duxlabs.dev"
      ];
      extra-trusted-public-keys = [
        "rex-rune.cachix.org-1:a4YAUumUdnqntmKL5x1x7tg5v6JQ7Th2S8oBIZlO71E="
        "dux-1:lrBykuzHKu9F6WsCbK83C9/uOrfqUY1kflRZtrUcMF0="
      ];
    };
  };
}
