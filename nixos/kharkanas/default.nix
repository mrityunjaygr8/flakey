# This is your system's configuration file.
# Use this to configure your system environment (it replaces /etc/nixos/configuration.nix)
{
  inputs,
  outputs,
  lib,
  config,
  pkgs,
  ...
}: {
  # You can import other NixOS modules here
  imports = [
    # If you want to use modules your own flake exports (from modules/nixos):
    # outputs.nixosModules.example

    # Or modules from other flakes (such as nixos-hardware):
    # inputs.hardware.nixosModules.common-cpu-amd
    # inputs.hardware.nixosModules.common-ssd

    # You can also split up your configuration and import pieces of it here:
    # ./users.nix

    # Import your generated (nixos-generate-config) hardware configuration
    ./hardware-configuration.nix
    ./disko-config.nix
    ../common
    ../../modules/nixos/gnome.nix
    ../../modules/nixos/gaming.nix
    # ../../modules/nixos/hyprland.nix
    ../../modules/nixos/rex.nix
    ../../modules/nixos/mango.nix
    ../../modules/nixos/dms-greeter.nix
  ];

  networking.hostName = "kharkanas";

  # rex server group membership (see modules/nixos/rex.nix)
  users.groups.rex.members = ["mgr8"];
}
