{
  inputs,
  lib,
  ...
}: {
  nix = {
    # This will add each flake input as a registry
    # To make nix3 commands consistent with your flake
    # 'nixpkgs' itself is already registered by the nixpkgs module, and points
    # at the nixpkgs this system is built from (not necessarily the flake's
    # unstable 'nixpkgs' input), so it is skipped here.
    registry =
      lib.mapAttrs (_: flake: {inherit flake;})
      (lib.filterAttrs
        (name: value: name != "nixpkgs" && lib.isType "flake" value)
        inputs);
    # This will additionally add your inputs to the system's legacy channels
    # Making legacy nix commands consistent as well, awesome!
    nixPath = ["/etc/nix/path"];
    settings = {
      # Enable flakes and new 'nix' command
      experimental-features = ["nix-command flakes"];
      # Deduplicate and optimize nix store
      auto-optimise-store = true;
      trusted-users = ["root" "@wheel"];
      substituters = [
        "https://cache.nixos.org"
        "https://nix-community.cachix.org"
        "https://cache.numtide.com"
        "https://hyprland.cachix.org"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      ];
      # rex-rune ships prebuilt packages to its own public Cachix. Without it,
      # every rex-rune bump builds Rune, Ghostty and the whole Rust tree from
      # source. The cache only hits while the input keeps its own nixpkgs pin,
      # so do not add `inputs.rex-rune.inputs.nixpkgs.follows = "nixpkgs"`.
      extra-substituters = [
        "https://rex-rune.cachix.org"
        "https://nix-cache.duxlabs.dev"
      ];
      extra-trusted-public-keys = [
        "rex-rune.cachix.org-1:a4YAUumUdnqntmKL5x1x7tg5v6JQ7Th2S8oBIZlO71E="
        "dux-1:lrBykuzHKu9F6WsCbK83C9/uOrfqUY1kflRZtrUcMF0="
      ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 15d";
    };
  };
}
