{
  pkgs ? import <nixpkgs> {},
}: let
  manifest = import ./lib/manifest.nix;
  packages = import ./lib/packages.nix;
in
  (
    if pkgs == null
    then {}
    else packages.mkPackages manifest pkgs
  )
  // {
    overlays.default = packages.mkOverlay manifest;
  }
