# This is your system's configuration file.
# Use this to configure your system environment (it replaces /etc/nixos/configuration.nix)
{
  outputs,
  lib,
  config,
  pkgs,
  ...
}: {
  # You can import other NixOS modules here

  imports = [
    ../../modules/nixos/nix-conf.nix
    ../../modules/nixos/sound.nix
    ../../modules/nixos/keebs.nix
    ../../modules/nixos/tailscale.nix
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
    };
  };

  # Expose each flake registry entry as a NIX_PATH entry (/etc/nix/path/<name>).
  # Entries registered by NixOS itself (e.g. 'nixpkgs') have no 'flake'
  # attribute, so fall back to the registry's path.
  environment.etc =
    lib.mapAttrs'
    (name: value: {
      name = "nix/path/${name}";
      value.source =
        if value.flake != null
        then value.flake
        else value.to.path;
    })
    (lib.filterAttrs
      (_: value: value.flake != null || (value.to.path or null) != null)
      config.nix.registry);

  # nix.package = pkgs.nixVersions.nix_2_23;

  # FIXME: Add the rest of your current configuration

  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  networking.networkmanager.enable = true; # Easiest to use and most distros use this by default.

  # TODO: This is just an example, be sure to use whatever bootloader you prefer
  boot.loader.systemd-boot.enable = true;

  # Set your time zone.
  time.timeZone = "Asia/Kolkata";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_IN";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkb.options in tty.
  # };

  # Enable the X11 windowing system.
  # services.xserver.enable = true;
  # services.xserver.displayManager.gdm.enable = true;
  # services.xserver.desktopManager.gnome.enable = true;

  # Configure keymap in X11
  services.xserver.xkb.layout = "in";
  services.xserver.xkb.variant = "eng";
  services.xserver.xkb.options = "caps:escape";

  services.usbmuxd.enable = true;
  services.usbmuxd.user = "mgr8";
  services.usbmuxd.package = pkgs.usbmuxd2;

  # Tailscale is enabled in ../../modules/nixos/tailscale.nix, imported above.

  # Enable CUPS to print documents.
  services.printing.enable = true;

  services.speechd.enable = lib.mkForce false;

  security.rtkit.enable = true;
  # TODO: Configure your system-wide user settings (groups, etc), add more users as needed.
  users.users = {
    # FIXME: Replace with your username
    mgr8 = {
      # TODO: You can set an initial password for your user.
      # If you do, you can skip setting a root password by passing '--no-root-passwd' to nixos-install.
      # Be sure to change it (using passwd) after rebooting!
      initialPassword = "password";
      isNormalUser = true;
      # Keep the systemd user manager, and Rex's personal server socket, alive
      # while logged out. The server itself still starts on first connection.
      linger = true;
      openssh.authorizedKeys.keys = [
        # TODO: Add your SSH public key(s) here, if you plan on using SSH to connect
      ];
      # TODO: Be sure to add any other groups you need (such as networkmanager, audio, docker, etc)
      extraGroups = ["wheel" "docker" "uucp" "dialout"];
    };
  };

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib # for numpy, which is for pandas
    ];
  };
  programs.ssh.startAgent = true;
  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    gcc
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    openssl
    cachix
    procps
    usbutils
    zmk-studio
    zmkbatx
  ];

  programs.solaar = {
    enable = true;
    userService = {
      enable = true;
    };
  };

  # This setups a SSH server. Very important if you're setting up a headless system.
  # Feel free to remove if you don't need it.
  services.openssh = {
    enable = true;
    settings = {
      # Forbid root login through SSH.
      PermitRootLogin = "no";
    };
  };

  virtualisation.docker.enable = true;
  virtualisation.docker.storageDriver = "btrfs";

  # Open ports in the firewall.
  # port 9090 is for calibre content server
  networking.firewall.allowedTCPPorts = [8000 3000 9090 8080 9323 4321];
  networking.firewall.allowedUDPPorts = [9090];

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "23.05";
}
