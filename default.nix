{
  pkgs ? import <nixpkgs> {},
}: let
  # Keep the new modules and the MCP v1 compatibility override in one
  # Python interpreter, so all transitive Python dependencies use the same scope.
  python = pkgs.python3.override {
    packageOverrides = final: prev: {
      dukpy = final.callPackage ./pkgs/dukpy {};
      pyobjc-framework-SystemConfiguration = final.callPackage ./pkgs/pyobjc-framework-SystemConfiguration {
        nixpkgsPath = pkgs.path;
      };
      pypac = final.callPackage ./pkgs/pypac {};
      markdown-to-confluence = final.callPackage ./pkgs/markdown-to-confluence {};
      mcp = final.mcp_1;
    };
  };
  pythonPackages = python.pkgs;
in
  {
    inherit (pythonPackages) pypac;
    dukpy = pythonPackages.toPythonApplication pythonPackages.dukpy;
    markdown-to-confluence = pythonPackages.toPythonApplication pythonPackages.markdown-to-confluence;
    mcp-atlassian = pkgs.callPackage ./pkgs/mcp-atlassian {python3Packages = pythonPackages;};

    # Expose the modules without putting the entire customised set into NUR.
    python3Packages =
      {
        inherit (pythonPackages) dukpy markdown-to-confluence pypac;
      }
      // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
        inherit (pythonPackages) pyobjc-framework-SystemConfiguration;
      };
  }
  // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
    inherit (pythonPackages) pyobjc-framework-SystemConfiguration;
  }
