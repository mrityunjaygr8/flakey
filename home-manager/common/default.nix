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
}
