{
  pkgs ? import <nixpkgs> {},
}: let
  sources = pkgs.callPackage ./_sources/generated.nix {};
  # Keep the new modules and the MCP v1 compatibility override in one
  # Python interpreter, so all transitive Python dependencies use the same scope.
  python = pkgs.python3.override {
    packageOverrides = final: _prev: {
      dukpy = final.callPackage ./pkgs/dukpy {source = sources.dukpy;};
      pyobjc-framework-SystemConfiguration = final.callPackage ./pkgs/pyobjc-framework-SystemConfiguration {
        nixpkgsPath = pkgs.path;
      };
      pypac = final.callPackage ./pkgs/pypac {source = sources.pypac;};
      markdown-to-confluence = final.callPackage ./pkgs/markdown-to-confluence {source = sources.markdown-to-confluence;};
      types-pexpect = final.callPackage ./pkgs/types-pexpect {source = sources.types-pexpect;};
      mcp = final.mcp_1;
    };
  };
  pythonPackages = python.pkgs;
in
  {
    inherit (pythonPackages) pypac types-pexpect;
    agent-deck = pkgs.callPackage ./pkgs/agent-deck {source = sources.agent-deck;};
    bitbucket-mcp = pkgs.callPackage ./pkgs/bitbucket-mcp {source = sources.bitbucket-mcp;};
    gcf-proxy = pkgs.callPackage ./pkgs/gcf-proxy {source = sources.gcf-proxy;};
    bosun = pkgs.callPackage ./pkgs/bosun {source = sources.bosun;};
    coderabbit = pkgs.callPackage ./pkgs/coderabbit {
      sources = {
        aarch64-darwin = sources.coderabbit-aarch64-darwin;
        x86_64-linux = sources.coderabbit-x86_64-linux;
      };
    };

    catppuccin-atuin = pkgs.callPackage ./pkgs/catppuccin-atuin {source = sources.catppuccin-atuin;};
    catppuccin-foot = pkgs.callPackage ./pkgs/catppuccin-foot {source = sources.catppuccin-foot;};
    catppuccin-fzf = pkgs.callPackage ./pkgs/catppuccin-fzf {source = sources.catppuccin-fzf;};
    dukpy = pythonPackages.toPythonApplication pythonPackages.dukpy;
    gnfinder = pkgs.callPackage ./pkgs/gnfinder {source = sources.gnfinder;};
    gnparser = pkgs.callPackage ./pkgs/gnparser {source = sources.gnparser;};
    kubernetes-mcp-server = pkgs.callPackage ./pkgs/kubernetes-mcp-server {source = sources.kubernetes-mcp-server;};
    markdown-to-confluence = pythonPackages.toPythonApplication pythonPackages.markdown-to-confluence;
    mcp-atlassian = pkgs.callPackage ./pkgs/mcp-atlassian {
      python3Packages = pythonPackages;
      source = sources.mcp-atlassian;
    };
    teamcity-mcp = pkgs.callPackage ./pkgs/teamcity-mcp {source = sources.teamcity-mcp;};
    opencode-model-router = pkgs.callPackage ./pkgs/opencode-model-router {source = sources.opencode-model-router;};

    sonarqube-mcp-server = pkgs.callPackage ./pkgs/sonarqube-mcp-server {source = sources.sonarqube-mcp-server;};

    # Expose the modules without putting the entire customised set into NUR.
    python3Packages =
      {
        inherit (pythonPackages) dukpy markdown-to-confluence pypac types-pexpect;
      }
      // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
        inherit (pythonPackages) pyobjc-framework-SystemConfiguration;
      };
  }
  // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
    inherit (pythonPackages) pyobjc-framework-SystemConfiguration;
  }
