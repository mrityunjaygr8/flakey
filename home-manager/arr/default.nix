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
  # You can import other home-manager modules here
  imports = [
    # If you want to use modules your own flake exports (from modules/home-manager):
    # outputs.homeManagerModules.example

    # Or modules exported from other flakes (such as nix-colors):
    # inputs.nix-colors.homeManagerModules.default

    # You can also split up your configuration and import pieces of it here:
    # ./nvim.nix
    ../common
    ../../modules/home-manager/sops.nix
    inputs.rex.homeManagerModules.default
  ];

  nixpkgs = {
    # You can add overlays here
    overlays = [
      # Add overlays your own flake exports (from overlays and pkgs dir):
      outputs.overlays.additions
      outputs.overlays.modifications

      # You can also add overlays exported from other flakes:
      # neovim-nightly-overlay.overlays.default

      # Or define it inline, for example:
      # (final: prev: {
      #   hi = final.hello.overrideAttrs (oldAttrs: {
      #     patches = [ ./change-hello-to-hi.patch ];
      #   });
      # })
    ];
    # Configure your nixpkgs instance
    config = {
      # Disable if you don't want unfree packages
      allowUnfree = true;
      # Workaround for https://github.com/nix-community/home-manager/issues/2942
      allowUnfreePredicate = _: true;
    };
  };

  # TODO: Set your username
  home = {
    username = "arr";
    homeDirectory = "/home/arr";
  };

  # Nicely reload system units when changing configs
  systemd.user.startServices = "sd-switch";

  # The arr Rex server is a user service, so it can use the same stable agent
  # socket as the terminals. It starts empty; unlock it once per boot with
  # `ssh-add ~/.ssh/id_rsa` in a Rex terminal.
  systemd.user.services.ssh-agent-rex = {
    Unit = {
      Description = "SSH agent for Rex terminals";
    };
    Service = {
      ExecStart = "${pkgs.openssh}/bin/ssh-agent -D -a %t/ssh-agent.sock";
      Restart = "on-failure";
      RestartSec = "2s";
    };
    Install.WantedBy = ["default.target"];
  };

  # Managed by this module instead of the NixOS system service. The user server
  # owns /run/user/<uid>/rex/server.sock, which Rex Rune uses; point it at the
  # persistent agent and start the agent first.
  #
  # Tailscale authenticates tailnet nodes before ssh runs, so accept their host
  # keys on first use. Rex connects over ssh non-interactively and cannot answer
  # the host-key prompt.
  programs.ssh = {
    enable = true;
    settings."*.tail07cfb.ts.net" = {
      StrictHostKeyChecking = "accept-new";
    };
  };

  services.rex = {
    enable = true;
    environment.SSH_AUTH_SOCK = "/run/user/1000/ssh-agent.sock";
  };

  systemd.user.services.rex = {
    Unit = {
      After = ["ssh-agent-rex.service"];
      Wants = ["ssh-agent-rex.service"];
    };
  };

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  home.stateVersion = "23.05";
}
