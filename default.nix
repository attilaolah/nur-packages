{
  pkgs ? import <nixpkgs> {},
}:
import ./lib/packages.nix {
  inherit pkgs;
  byNameDir = ./pkgs/by-name;
  sourcesFile = ./_sources/generated.nix;

  packages = [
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

  platformPackages.coderabbit = [
    # keep-sorted start
    "aarch64-darwin"
    "x86_64-linux"
    # keep-sorted end
  ];

  python = {
    aliases.mcp = "mcp_1";
    applicationModules = [
      # keep-sorted start
      "dukpy"
      "markdown-to-confluence"
      # keep-sorted end
    ];
    applications = [
      # keep-sorted start
      "mcp-atlassian"
      # keep-sorted end
    ];
    darwinNixpkgsLibraries = [
      # keep-sorted start
      "pyobjc-framework-SystemConfiguration"
      # keep-sorted end
    ];
    libraries = [
      # keep-sorted start
      "pypac"
      "types-pexpect"
      # keep-sorted end
    ];
  };
}
