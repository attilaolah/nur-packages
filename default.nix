{
  pkgs ? import <nixpkgs> {},
}: let
  manifest = import ./lib/manifest.nix;
  packages = import ./lib/packages.nix;
in
  packages.mkPackages manifest pkgs
  // {
    overlays.default = packages.mkOverlay manifest;
  }
