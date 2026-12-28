# Custom packages, that can be defined similarly to ones from nixpkgs
# You can build them using 'nix build .#<name>'
pkgs: {
  openpencil = pkgs.callPackage ./openpencil.nix {};
}
