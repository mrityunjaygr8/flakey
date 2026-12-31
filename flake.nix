{
  description = "Your new nix config";

  inputs = {
    # Nixpkgs
    # You can access packages and modules from different nixpkgs revs
    # at the same time. Here's an working example:
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    rex.url = "https://pkgs.superlogical.com/rex/nix/snapshot.tar.gz";
    rex-rune.url = "github:shuv1337/rex-rune/v0.24.0";

    # Home manager
    home-manager.url = "github:nix-community/home-manager/master";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nixpkgs-master.url = "github:NixOS/nixpkgs/master";

    # Stable release, used by servers that should not track unstable.
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.11";

    llm-agents.url = "github:numtide/llm-agents.nix";
    llm-agents.inputs.nixpkgs.follows = "nixpkgs";
    # bun-unstable.url = "github:arch-fan/nixpkgs/bun-1.3.10";
    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    # hyprland.url = "github:hyprwm/Hyprland";
    # hyprsplit.url = "github:shezdy/hyprsplit";
    # hyprsplit.inputs.hyprland.follows = "hyprland";
    #
    # # Quickshell-based screenshot overlay for Hyprland
    # hyprquickframe.url = "github:Ronin-CK/HyprQuickFrame";
    # hyprquickframe.inputs.nixpkgs.follows = "nixpkgs";

    mangowm.url = "github:mangowm/mango";
    mangowm.inputs.nixpkgs.follows = "nixpkgs";

    dms = {
      url = "github:AvengeMedia/DankMaterialShell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dank-greeter = {
      url = "github:AvengeMedia/dank-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    iloader.url = "github:nab138/iloader";
    iloader.inputs.nixpkgs.follows = "nixpkgs";

    # Only used for its Home Manager module (service/settings). The package
    # itself comes from nixpkgs (pkgs.anomaly-hex), which is binary-cached.
    hex = {
      url = "github:anomalyco/hex";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Canonical Radicle main commit 7bc48e712584ed610b51fb45be48e940a2a0d58b
    # (mirror), packaged with its own pinned rust-overlay toolchain.
    pengvin.url = "git+https://git.gtahub.st/joshdude/PengVIn.git?rev=7bc48e712584ed610b51fb45be48e940a2a0d58b";
    pengvin.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = {
    self,
    nixpkgs,
    nixpkgs-master,
    home-manager,
    sops-nix,
    iloader,
    disko,
    ...
  } @ inputs: let
    inherit (self) outputs;
    # Supported systems for your flake packages, shell, etc.
    systems = [
      "x86_64-linux"
      # "aarch64-darwin"
    ];
    # This is a function that generates an attribute by calling a function you
    # pass to it, with each system as an argument
    forAllSystems = nixpkgs.lib.genAttrs systems;
  in {
    # Your custom packages
    # Accessible through 'nix build', 'nix shell', etc
    packages = forAllSystems (system:
      (import ./pkgs nixpkgs.legacyPackages.${system})
      // {
        # Upstream omits aws-lc from buildInputs while cargoSetupHook sets
        # AWS_LC_SYS_USE_SYSTEM=1, so aws-lc-sys panics during the build.
        pengvin = (inputs.pengvin.packages.${system}.pengvin).overrideAttrs (old: {
          buildInputs = (old.buildInputs or []) ++ [nixpkgs.legacyPackages.${system}.aws-lc];
        });
      });
    # Formatter for your nix files, available through 'nix fmt'
    # Other options beside 'alejandra' include 'nixpkgs-fmt'
    formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.alejandra);

    # Your custom packages and modifications, exported as overlays
    overlays = import ./overlays {inherit inputs;};
    # Reusable nixos modules you might want to export
    # These are usually stuff you would upstream into nixpkgs
    nixosModules = import ./modules/nixos;
    # Reusable home-manager modules you might want to export
    # These are usually stuff you would upstream into home-manager
    homeManagerModules = import ./modules/home-manager;

    # NixOS configuration entrypoint
    # Available through 'nixos-rebuild --flake .#your-hostname'
    nixosConfigurations = {
      # FIXME replace with your hostname
      kharkanas = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/kharkanas
          ./modules/nixos/sops.nix
          disko.nixosModules.disko
        ];
      };
      black-coral = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/black-coral
          ./modules/nixos/sops.nix
          disko.nixosModules.disko
        ];
      };
      arr = inputs.nixpkgs-stable.lib.nixosSystem {
        specialArgs = {inherit inputs outputs;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/arr
          ./modules/nixos/sops.nix
        ];
      };
      # Temporary escape hatch while arr is being moved to nixos-stable.
      # Same configuration, built against nixpkgs-unstable.
      arr-unstable = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/arr
          ./modules/nixos/sops.nix
        ];
      };
    };

    # Standalone home-manager configuration entrypoint
    # Available through 'home-manager --flake .#your-username@your-hostname'
    homeConfigurations = {
      # FIXME replace with your username@hostname
      "mgr8" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux; # Home-manager requires 'pkgs' instance
        extraSpecialArgs = {inherit inputs outputs nixpkgs-master;};
        modules = [
          # > Our main home-manager configuration file <
          ./home-manager/mgr8
          # cosmic-manager.homeManagerModules.cosmic-manager
          # {
          #   home.packages = [ghostty.packages.x86_64-linux.default];
          # }
        ];
      };
      "arr" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux; # Home-manager requires 'pkgs' instance
        extraSpecialArgs = {inherit inputs outputs;};
        modules = [
          # > Our main home-manager configuration file <
          ./home-manager/arr
        ];
      };
    };
  };
}
