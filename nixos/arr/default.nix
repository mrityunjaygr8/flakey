# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).
{
  inputs,
  outputs,
  config,
  lib,
  pkgs,
  ...
}: {
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix

    ../../modules/nixos/nix-conf.nix
    ../../modules/nixos/k3s.nix
    ../../modules/nixos/rex.nix
    ../../modules/nixos/tailscale.nix
    ./compose.nix
  ];

  # rex server: unix socket only (/run/rex/server.sock), like kharkanas. Access
  # from another machine uses rex's own ssh transport, which needs no TCP
  # listener and no anonymous access:
  #   rex hosts add arr ssh://arr
  #   rex -S arr whoami          # or: rex-rune --endpoint arr
  # `arr` must be able to open the socket, hence the rex group membership.
  users.groups.rex.members = ["arr"];

  # Rex starts every terminal workload as the service account, and it cannot
  # switch to the connecting client's uid. The default `rex` system user has
  # nologin as its shell, so terminals opened over this connection would only
  # print "This account is currently not available" and exit. Run the server as
  # the account that owns this host's work instead.
  services.rex.user = "arr";

  # Keep the systemd user manager, and the ssh-agent-rex user service, running
  # at boot so Rex terminals on arr have an agent without an interactive login.
  users.users.arr.linger = true;

  # The Rex system service cannot inherit an agent from a login session. Use the
  # stable socket created by the ssh-agent-rex user service instead.
  services.rex.environment.SSH_AUTH_SOCK = "/run/user/${toString config.users.users.arr.uid}/ssh-agent.sock";

  # Terminals are started from the service environment, not from a login
  # session, so they only inherit systemd's minimal default PATH (coreutils,
  # findutils, ...). Bash starts with that, but fish's config -- and every
  # program run in a terminal -- expects the login PATH that /etc/profile sets,
  # including the home-manager profile and /run/current-system/sw/bin. Without
  # it even `which` and fzf are "command not found" in a rex terminal. This has
  # to target the unit directly: NixOS derives the unit's PATH from its `path`
  # option, so setting services.rex.environment.PATH would only conflict with
  # it (that option resolves priorities before the value reaches the unit).
  systemd.services.rex.environment.PATH = lib.mkForce (
    lib.concatStringsSep ":" [
      "/run/wrappers/bin"
      "${config.users.users.arr.home}/.nix-profile/bin"
      "/nix/profile/bin"
      "${config.users.users.arr.home}/.local/state/nix/profile/bin"
      "/etc/profiles/per-user/arr/bin"
      "/nix/var/nix/profiles/default/bin"
      "/run/current-system/sw/bin"
    ]
  );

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

  # FIXME: Add the rest of your current configuration

  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  networking.networkmanager.enable = true; # Easiest to use and most distros use this by default.

  # Set your time zone.
  time.timeZone = "Asia/Kolkata";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_IN";
  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.supportedFilesystems = ["ntfs"];

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib # for numpy, which is for pandas
    ];
  };
  networking.hostName = "arr"; # Define your hostname.
  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  # networking.networkmanager.enable = true;  # Easiest to use and most distros use this by default.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  # i18n.defaultLocale = "en_US.UTF-8";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkb.options in tty.
  # };

  # Enable the X11 windowing system.
  # services.xserver.enable = true;

  # Configure keymap in X11
  # services.xserver.xkb.layout = "us";
  # services.xserver.xkb.options = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  # Enable sound.
  # sound.enable = true;
  # hardware.pulseaudio.enable = true;

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.arr = {
    isNormalUser = true;
    # Pin the UID so the Rex SSH agent socket path in the system service
    # matches the path the ssh-agent-rex user service uses (%t).
    uid = 1000;
    extraGroups = ["wheel" "docker"]; # Enable ‘sudo’ for the user.
    packages = with pkgs; [
    ];
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    gcc
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    openssl
    cachix
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    lazygit
    lazydocker
    neovim
    git
    wget
    docker-compose
    dive
    dig
    ntfs3g
    # podman-compose
  ];
  virtualisation.docker.enable = true;
  # virtualisation.docker.daemonConfig.ipv6 = true;
  # virtualisation.docker.daemonConfig."fixed-cidr-v6" = "fd00::/80";
  virtualisation.docker.daemon.settings = {
    fixed-cidr-v6 = "fd00::/80";
    ipv6 = true;
    live-restore = true;
  };

  # Docker 29 shells out to `nft` for its nftables cleanup, and nixpkgs's
  # dockerd wrapper only puts iptables in PATH. Without the tool every start
  # logs "Failed to find nft tool" and stale nftables rules are never removed.
  virtualisation.docker.extraPackages = [pkgs.nftables];

  # k3s's kube-router network-policy controller rewrites the whole iptables
  # filter table in a burst during k3s startup: `iptables -t filter -S`, then
  # `iptables-restore -T filter` from that snapshot, with neither -w nor
  # --noflush. A chain created between the two calls is deleted. If dockerd
  # creates DOCKER-FORWARD in that window, setupIPChains rolls back, the daemon
  # fails, and the retry wipes the bridge network store, leaving arr_default
  # uncreatable. Start docker once the startup burst is over instead.
  systemd.services.docker-wait-for-k3s = {
    description = "wait for k3s iptables churn to settle before starting docker";
    wantedBy = ["multi-user.target"];
    after = ["k3s.service"];
    before = ["docker.service"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.coreutils}/bin/sleep 45";
    };
  };

  # tailscaled installs its own iptables/nft rules too, so let k3s's startup
  # burst settle before it starts (same window docker-wait-for-k3s covers).
  # Also keeps tailscaled from racing dockerd over shared chains at boot.
  systemd.services.tailscaled.after = ["docker-wait-for-k3s.service"];

  # The *.imparham.in wildcard (public DNS, plus pihole's explicit records)
  # points at this host's LAN address, and tailnet devices that are not on the
  # LAN cannot route 192.168.1.0/24. Advertise just this address so nginx on
  # :443 -- which SNI-routes *.local.imparham.in to the docker Traefik and
  # *.k8s.imparham.in to k3s -- is reachable from the tailnet. A /32 destined
  # for this host is delivered locally, so no IP forwarding is involved and the
  # rest of the LAN stays private; widen to 192.168.1.0/24 (and set
  # useRoutingFeatures = "server" for forwarding) only if other LAN hosts
  # should be reachable too.
  services.tailscale.extraSetFlags = lib.mkAfter ["--advertise-routes=192.168.1.193/32"];

  # dockerd starts containers with `restart: unless-stopped` as soon as it is
  # up. If that happens before /mnt/media is mounted, those containers bind the
  # empty directory underneath the mount and never see the media disk until
  # they are recreated (library lists fine, playback fails). Wait for the mount
  # attempt to finish, without making docker depend on it: if the disk is
  # missing, docker still starts and arr-media-watchdog reports it.
  # NB: these must be the typed options -- `unitConfig.after` is emitted
  # verbatim and systemd ignores lowercase directives.
  # It also waits for docker-wait-for-k3s.service, which holds docker back
  # until k3s's startup iptables churn is over.
  systemd.services.docker = {
    wants = ["mnt-media.mount" "docker-wait-for-k3s.service"];
    after = ["mnt-media.mount" "docker-wait-for-k3s.service"];
  };
  # virtualisation.containers.enable = true;
  # virtualisation = {
  #   podman = {
  #     enable = true;
  #     dockerCompat = true;
  #     defaultNetwork.settings.dns_enabled = true;
  #   };
  # };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;
  services.nginx = {
    enable = true;

    # Stream (layer 4 TCP proxy) for SNI-based routing on 443
    streamConfig = ''
      map $ssl_preread_server_name $backend_tls {
        ~\.k8s\.imparham\.in$     127.0.0.1:9443;
        ~\.local\.imparham\.in$   127.0.0.1:7443;
        default                   127.0.0.1:7443;
      }
      server {
        listen 443;
        ssl_preread on;
        proxy_pass $backend_tls;
      }
    '';

    virtualHosts."catchall" = {
      listen = [
        {
          addr = "0.0.0.0";
          port = 80;
        }
      ];
      serverName = "_";
      serverAliases = ["*.imparham.in"];
      onlySSL = false;
      extraConfig = ''
        return 301 https://$host$request_uri;
      '';
    };
  };

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "23.11"; # Did you read the comment?
}
