{
  pkgs ? import <nixpkgs> {},
}: let
  sources = pkgs.callPackage ./_sources/generated.nix {};
  # Keep the new modules and the MCP v1 compatibility override in one
  # Python interpreter, so all transitive Python dependencies use the same scope.
  python = pkgs.python3.override {
    packageOverrides = final: _prev: {
      dukpy = final.callPackage ./pkgs/by-name/du/dukpy/package.nix {source = sources.dukpy;};
      pyobjc-framework-SystemConfiguration = final.callPackage ./pkgs/by-name/py/pyobjc-framework-SystemConfiguration/package.nix {
        nixpkgsPath = pkgs.path;
      };
      pypac = final.callPackage ./pkgs/by-name/py/pypac/package.nix {source = sources.pypac;};
      markdown-to-confluence = final.callPackage ./pkgs/by-name/ma/markdown-to-confluence/package.nix {source = sources.markdown-to-confluence;};
      types-pexpect = final.callPackage ./pkgs/by-name/ty/types-pexpect/package.nix {source = sources.types-pexpect;};
      mcp = final.mcp_1;
    };
  };
  pythonPackages = python.pkgs;
in
  {
    inherit (pythonPackages) pypac types-pexpect;
    agent-deck = pkgs.callPackage ./pkgs/by-name/ag/agent-deck/package.nix {source = sources.agent-deck;};
    bitbucket-mcp = pkgs.callPackage ./pkgs/by-name/bi/bitbucket-mcp/package.nix {source = sources.bitbucket-mcp;};
    gcf-proxy = pkgs.callPackage ./pkgs/by-name/gc/gcf-proxy/package.nix {source = sources.gcf-proxy;};
    bosun = pkgs.callPackage ./pkgs/by-name/bo/bosun/package.nix {source = sources.bosun;};
    coderabbit = pkgs.callPackage ./pkgs/by-name/co/coderabbit/package.nix {
      sources = {
        aarch64-darwin = sources.coderabbit-aarch64-darwin;
        x86_64-linux = sources.coderabbit-x86_64-linux;
      };
    };

    catppuccin-atuin = pkgs.callPackage ./pkgs/by-name/ca/catppuccin-atuin/package.nix {source = sources.catppuccin-atuin;};
    catppuccin-foot = pkgs.callPackage ./pkgs/by-name/ca/catppuccin-foot/package.nix {source = sources.catppuccin-foot;};
    catppuccin-fzf = pkgs.callPackage ./pkgs/by-name/ca/catppuccin-fzf/package.nix {source = sources.catppuccin-fzf;};
    dukpy = pythonPackages.toPythonApplication pythonPackages.dukpy;
    gnfinder = pkgs.callPackage ./pkgs/by-name/gn/gnfinder/package.nix {source = sources.gnfinder;};
    gnparser = pkgs.callPackage ./pkgs/by-name/gn/gnparser/package.nix {source = sources.gnparser;};
    kubernetes-mcp-server = pkgs.callPackage ./pkgs/by-name/ku/kubernetes-mcp-server/package.nix {source = sources.kubernetes-mcp-server;};
    markdown-to-confluence = pythonPackages.toPythonApplication pythonPackages.markdown-to-confluence;
    mcp-atlassian = pkgs.callPackage ./pkgs/by-name/mc/mcp-atlassian/package.nix {
      python3Packages = pythonPackages;
      source = sources.mcp-atlassian;
    };
    teamcity-mcp = pkgs.callPackage ./pkgs/by-name/te/teamcity-mcp/package.nix {source = sources.teamcity-mcp;};
    opencode-model-router = pkgs.callPackage ./pkgs/by-name/op/opencode-model-router/package.nix {source = sources.opencode-model-router;};

    sonarqube-mcp-server = pkgs.callPackage ./pkgs/by-name/so/sonarqube-mcp-server/package.nix {source = sources.sonarqube-mcp-server;};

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
