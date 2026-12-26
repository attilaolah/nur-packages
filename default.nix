{
  pkgs ? import <nixpkgs> {},
}: let
  inherit (pkgs) lib;
  sources = pkgs.callPackage ./_sources/generated.nix {};
  callByName = callPackage: name:
    callPackage ./pkgs/by-name/${lib.toLower (builtins.substring 0 2 name)}/${name}/package.nix;
  callByNameWithSource = callPackage: name:
    callByName callPackage name {source = sources.${name};};

  pythonApplicationNames = [
    # keep-sorted start
    "dukpy"
    "markdown-to-confluence"
    # keep-sorted end
  ];
  pythonLibraryNames = [
    # keep-sorted start
    "pypac"
    "types-pexpect"
    # keep-sorted end
  ];
  pythonModuleNames = pythonApplicationNames ++ pythonLibraryNames;

  # Keep the new modules and the MCP v1 compatibility override in one
  # Python interpreter, so all transitive Python dependencies use the same scope.
  python = pkgs.python3.override {
    packageOverrides = final: _prev:
      lib.genAttrs pythonModuleNames (callByNameWithSource final.callPackage)
      // {
        mcp = final.mcp_1;
        pyobjc-framework-SystemConfiguration = callByName final.callPackage "pyobjc-framework-SystemConfiguration" {
          nixpkgsPath = pkgs.path;
        };
      };
  };
  pythonPackages = python.pkgs;

  darwinPythonPackages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
    inherit (pythonPackages) pyobjc-framework-SystemConfiguration;
  };

  topLevelPackageNames = [
    # keep-sorted start
    "agent-deck"
    "bitbucket-mcp"
    "bosun"
    "catppuccin-atuin"
    "catppuccin-foot"
    "catppuccin-fzf"
    "gcf-proxy"
    "gnfinder"
    "gnparser"
    "kubernetes-mcp-server"
    "opencode-model-router"
    "sonarqube-mcp-server"
    "teamcity-mcp"
    # keep-sorted end
  ];
in
  lib.genAttrs topLevelPackageNames (callByNameWithSource pkgs.callPackage)
  // lib.genAttrs pythonApplicationNames (name: pythonPackages.toPythonApplication pythonPackages.${name})
  // lib.getAttrs pythonLibraryNames pythonPackages
  // {
    coderabbit = callByName pkgs.callPackage "coderabbit" {
      sources = {
        aarch64-darwin = sources.coderabbit-aarch64-darwin;
        x86_64-linux = sources.coderabbit-x86_64-linux;
      };
    };
    mcp-atlassian = callByName pkgs.callPackage "mcp-atlassian" {
      python3Packages = pythonPackages;
      source = sources.mcp-atlassian;
    };

    # Expose the modules without putting the entire customised set into NUR.
    python3Packages = lib.getAttrs pythonModuleNames pythonPackages // darwinPythonPackages;
  }
  // darwinPythonPackages
