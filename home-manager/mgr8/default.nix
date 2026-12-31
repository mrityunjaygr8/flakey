# This is your home-manager configuration file
# Use this to configure your home environment (it replaces ~/.config/nixpkgs/home.nix)
{
  inputs,
  outputs,
  lib,
  config,
  pkgs,
  ...
}: let
  # opencodePackage = inputs.opencode.packages.${pkgs.stdenv.hostPlatform.system}.default;
  # patchedOpencodePackage = opencodePackage.overrideAttrs (old: {
  #   preBuild =
  #     (old.preBuild or "")
  #     + ''
  #       mkdir -p .github
  #       cp ${inputs.opencode}/.github/TEAM_MEMBERS .github/TEAM_MEMBERS
  #     '';
  # });
in {
  # You can import other home-manager modules here
  imports = [
    # If you want to use modules your own flake exports (from modules/home-manager):
    # outputs.homeManagerModules.example

    # Or modules exported from other flakes (such as nix-colors):
    # inputs.nix-colors.homeManagerModules.default

    # You can also split up your configuration and import pieces of it here:
    # ./nvim.nix
    ../common
    ../../modules/home-manager/dank-material-shell.nix
    ../../modules/home-manager/dsh.nix
    ../../modules/home-manager/hex.nix
    # ../../modules/home-manager/hyprland.nix
    ../../modules/home-manager/mango.nix
    ../../modules/home-manager/opencode.nix
    ../../modules/home-manager/pengvin.nix
    ../../modules/home-manager/pi.nix
    ../../modules/home-manager/rex-rune.nix
    ../../modules/home-manager/sops.nix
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
    username = "mgr8";
    homeDirectory = "/home/mgr8";
  };

  # Add stuff for your user as you see fit:
  # programs.neovim.enable = true;
  # home.packages = with pkgs; [ steam ];

  # Nicely reload system units when changing configs
  systemd.user.startServices = "sd-switch";

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  home.stateVersion = "23.05";

  home.packages = with pkgs; [
    # yaak
    amazon-ecr-credential-helper
    iloader
    # inputs.iloader.packages.${pkgs.system}.default
    # jetbrains.idea-community-bin
    typst
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-desktop
    beamMinimal28Packages.elixir
    bottom
    calibre
    # (pkgs.callPackage ./../../pkgs/calibre {})
    awscli2
    ssm-session-manager-plugin
    bun
    obsidian
    openpencil
    openpencil-mcp
    xan
    tesseract
    ghostty
    wezterm
    kitty
    restic
    nmap
    kazam
    atkinson-hyperlegible
    onlyoffice-desktopeditors
    # code-cursor
    ares-cli
    # opencode
    uv
    trivy
    # pgadmin4-desktopmode
    shellcheck
    posting
    git-crypt
    # ollama
    # start for crafting interpretters
    # jetbrains.clion
    # jetbrains.idea-ultimate
    # kotlin
    # end for crafting interpretters
    kubectl
    ibmcloud-cli
    kubernetes-helm
    # azure-cli
    # beekeeper-studio
    opentofu
    # httpie-desktop
    xsel
    gh
    less
    bruno
    git-credential-manager
    dust
    bottom
    html-tidy
    nodejs
    bind
    fastfetch
    # zed-editor
    jq
    unzip
    go
    # pika-backup
    # pnpm_8
    yarn
    # pnpm_9
    pnpm_10
    # nodePackages.npm
    pre-commit
    uget
    postman
    nh
    yazi
    nerd-fonts.fira-code
    nerd-fonts.terminess-ttf
    nerd-fonts.gohufont
    nerd-fonts.symbols-only
    nerd-fonts.jetbrains-mono
    nerd-fonts._0xproto
    nerd-fonts.lilex
    ioskeley-mono.term-nf
  ];

  programs.firefox = {
    enable = true;

    # Keep Firefox's existing profile location (~/.mozilla/firefox).
    configPath = ".mozilla/firefox";

    # Firefox's SearchEngines policy injects these at runtime, so the existing
    # profile (bookmarks, logins) stays untouched.
    policies.SearchEngines = {
      Default = "Google";

      Add = [
        {
          Name = "Nix Packages";
          URLTemplate = "https://search.nixos.org/packages?channel=unstable&query={searchTerms}";
          Alias = "np";
        }
        {
          Name = "NixOS Wiki";
          URLTemplate = "https://wiki.nixos.org/w/index.php?search={searchTerms}";
          Alias = "nw";
        }
      ];

      Remove = ["Bing"];
    };
  };

  programs.zed-editor = {
    enable = true;
    # extenstions = ["nix"];
    userKeymaps = [
      {
        "context" = "Workspace";
        "bindings" = {
          "space w" = "workspace::Save";
          "space q a" = "pane::CloseAllItems";
          "space q b" = "pane::CloseActiveItem";
        };
      }
    ];
    userSettings = {
      "vim_mode" = true;
      "ui_font_size" = 16;
      "buffer_font_size" = 16;
      "theme" = {
        "mode" = "system";
        "light" = "One Light";
        "dark" = "Snowflake Original";
      };
      "terminal" = {
        "shell" = {"program" = "fish";};
        "detect_venv" = {
          "on" = {
            "directories" = [".venv" "venv"];
            "activate_script" = "fish";
          };
        };
      };
      "ui_font_family" = "Geist Mono";
    };
  };

  # programs.opencode = {
  #   enable = true;
  #   # package = inputs.opencode.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
  #   #   inherit (pkgs) bun;
  #   # };
  #   package = (inputs.opencode.packages.${pkgs.stdenv.hostPlatform.system}.default.override
  #     {
  #       inherit (pkgs) bun;
  #     }).overrideAttrs (old: {
  #     preBuild =
  #       (old.preBuild or "")
  #       + ''
  #         substituteInPlace packages/opencode/src/cli/cmd/generate.ts \
  #           --replace-fail 'const prettier = await import("prettier")' 'const prettier: any = { format: async (s: string) => s }' \
  #           --replace-fail 'const babel = await import("prettier/plugins/babel")' 'const babel = {}' \
  #           --replace-fail 'const estree = await import("prettier/plugins/estree")' 'const estree = {}'
  #       '';
  #   });
  # };
  programs.chromium = {
    enable = true;
    commandLineArgs = ["--enable-features=UseOzonePlatform" "--ozone-platform=wayland"];
  };

  programs.alacritty = {
    enable = true;
    settings = {
      terminal = {
        shell = "fish";
      };
      font = {
        normal = {
          family = "Geist Mono";
        };
        size = 16.0;
      };
      env = {
        TERM = "xterm-256color";
      };
      colors = {
        primary = {
          background = "#1e1e2e";
          foreground = "#cdd6f4";
          dim_foreground = "#7f849c";
          bright_foreground = "#cdd6f4";
        };
        cursor = {
          text = "#1e1e2e";
          cursor = "#f5e0dc";
        };
        vi_mode_cursor = {
          text = "#1e1e2e";
          cursor = "#b4befe";
        };
        search = {
          matches = {
            foreground = "#1e1e2e";
            background = "#a6adc8";
          };
          focused_match = {
            foreground = "#1e1e2e";
            background = "#a6e3a1";
          };
        };
        footer_bar = {
          foreground = "#1e1e2e";
          background = "#a6adc8";
        };
        hints = {
          start = {
            foreground = "#1e1e2e";
            background = "#f9e2af";
          };
          end = {
            foreground = "#1e1e2e";
            background = "#a6adc8";
          };
        };
        selection = {
          text = "#1e1e2e";
          background = "#f5e0dc";
        };
        normal = {
          black = "#45475a";
          red = "#f38ba8";
          green = "#a6e3a1";
          yellow = "#f9e2af";
          blue = "#89b4fa";
          magenta = "#f5c2e7";
          cyan = "#94e2d5";
          white = "#bac2de";
        };
        bright = {
          black = "#585b70";
          red = "#f38ba8";
          green = "#a6e3a1";
          yellow = "#f9e2af";
          blue = "#89b4fa";
          magenta = "#f5c2e7";
          cyan = "#94e2d5";
          white = "#a6adc8";
        };
        dim = {
          black = "#45475a";
          red = "#f38ba8";
          green = "#a6e3a1";
          yellow = "#f9e2af";
          blue = "#89b4fa";
          magenta = "#f5c2e7";
          cyan = "#94e2d5";
          white = "#bac2de";
        };
        indexed_colors = [
          {
            index = 16;
            color = "#fab387";
          }
          {
            index = 17;
            color = "#f5e0dc";
          }
        ];
      };
    };
  };

  home.sessionPath = [
    "$HOME/.local/bin"
    "$HOME/flakey/scripts"
  ];
  home.sessionVariables = {
    EDITOR = "nvim";
    TERMINAL = "rex-rune";
  };

  # services.gpg-agent = {
  #   enable = true;
  # };

  programs = {
    ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings = {
        # Tailscale authenticates tailnet nodes before ssh runs, so accept
        # their host keys on first use. Rex reaches the other machines over
        # ssh non-interactively and cannot answer the host-key prompt; without
        # this it fails on any host that has not already stored the FQDN.
        "*.tail07cfb.ts.net" = {
          StrictHostKeyChecking = "accept-new";
        };
        # AceCloud Mumbai bastion (public entry point)
        bastion = {
          HostName = "103.189.172.248";
          User = "ubuntu";
          IdentityFile = "~/.ssh/vlcm-acecloud.pem";
          ServerAliveInterval = 30;
          StrictHostKeyChecking = "accept-new";
        };
        # VLCM app instance (Pro 4500; private; reached through the bastion or
        # the tailnet).
        spot = {
          HostName = "10.20.1.116";
          User = "ubuntu";
          IdentityFile = "~/.ssh/vlcm-acecloud.pem";
          ProxyJump = "bastion";
          ServerAliveInterval = 30;
          StrictHostKeyChecking = "accept-new";
        };
        # # NixOS LAN box (k3s control-plane node)
        # arr = {
        #   HostName = "192.168.1.193";
        #   User = "arr";
        #   ServerAliveInterval = 30;
        #   StrictHostKeyChecking = "accept-new";
        # };
        # # Same box, but with a dedicated key so tools that shell out to ssh
        # # (rex) work without the desktop agent. The key is only offered here.
        # arr-rex = {
        #   HostName = "192.168.1.193";
        #   User = "arr";
        #   IdentityFile = "~/.ssh/id_ed25519_rex";
        #   IdentitiesOnly = true;
        #   ServerAliveInterval = 30;
        #   StrictHostKeyChecking = "accept-new";
        # };
      };
    };

    home-manager = {
      enable = true;
    };
    tealdeer = {
      enable = true;
      settings = {
        updates = {
          auto_update = true;
          auto_update_interval_hours = 24;
        };
      };
    };
    gh-dash = {
      enable = true;
      settings = {
        repoPaths = {
          "egyanamtech/vlcm_fetcher" = "~/stuff/vlcm/vlcm_fetcher/";
          "egyanamtech/vlcm_backend" = "~/stuff/vlcm/vlcm_fetcher/vlcm_backend";
          "egyanamtech/vlcm_frontend_react" = "~/stuff/vlcm/vlcm_fetcher/vlcm_frontend";
        };
      };
    };
  };

  home.file = {
    ".config/ghostty/config" = {
      text = ''
        # font-family = IoskeleyMonoTerm Nerd Font
        font-family = Geist Mono
        # font-family = Terminess Nerd Font Mono
        # font-family = Lilex Nerd Font
        # font-family = 0xProto Nerd Font Mono
        font-size = 16
        command = fish
        theme = Ayu Mirage
      '';
    };
  };
}
