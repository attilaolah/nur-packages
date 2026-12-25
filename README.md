# NUR

[Nix User Repository (NUR)](https://github.com/nix-community/NUR) maintained by [attilaolah].

[attilaolah]: https://github.com/attilaolah

## Packages

| Package                                                | nixpkgs PR                                              | Latest release                                                                                       | Repology                                                                                                                |
| ------------------------------------------------------ | ------------------------------------------------------- | ---------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| `agent-deck`                                           |                                                         | [asheshgoplani/agent-deck](https://github.com/asheshgoplani/agent-deck/releases)                     | [agent-deck](https://repology.org/project/agent-deck)                                                                   |
| `bitbucket-mcp`                                        |                                                         | [MatanYemini/bitbucket-mcp (tags)](https://github.com/MatanYemini/bitbucket-mcp/tags)                |                                                                                                                         |
| `bosun`                                                |                                                         | [yetidevworks/bosun](https://github.com/yetidevworks/bosun/releases)                                 | [bosun](https://repology.org/project/bosun)                                                                             |
| `catppuccin-atuin`                                     |                                                         | [catppuccin/atuin (commits)](https://github.com/catppuccin/atuin/commits/main)                       |                                                                                                                         |
| `catppuccin-foot`                                      |                                                         | [catppuccin/foot (commits)](https://github.com/catppuccin/foot/commits/main)                         |                                                                                                                         |
| `catppuccin-fzf`                                       |                                                         | [catppuccin/fzf (commits)](https://github.com/catppuccin/fzf/commits/main)                           |                                                                                                                         |
| `coderabbit`                                           |                                                         | [cli.coderabbit.ai](https://cli.coderabbit.ai/releases/latest/VERSION)                               | [coderabbit](https://repology.org/project/coderabbit)                                                                   |
| `gcf-proxy`                                            |                                                         | [blackwell-systems/gcf-proxy](https://github.com/blackwell-systems/gcf-proxy/releases)               |                                                                                                                         |
| `gnfinder`                                             | [#506865](https://github.com/NixOS/nixpkgs/pull/506865) | [gnames/gnfinder](https://github.com/gnames/gnfinder/releases)                                       | [gnfinder](https://repology.org/project/gnfinder)                                                                       |
| `gnparser`                                             | [#506869](https://github.com/NixOS/nixpkgs/pull/506869) | [gnames/gnparser](https://github.com/gnames/gnparser/releases)                                       |                                                                                                                         |
| `kubernetes-mcp-server`                                |                                                         | [containers/kubernetes-mcp-server](https://github.com/containers/kubernetes-mcp-server/releases)     | [kubernetes-mcp-server](https://repology.org/project/kubernetes-mcp-server)                                             |
| `mcp-atlassian`                                        | [#567590](https://github.com/NixOS/nixpkgs/pull/567590) | [sooperset/mcp-atlassian](https://github.com/sooperset/mcp-atlassian/releases)                       | [mcp-atlassian](https://repology.org/project/mcp-atlassian)                                                             |
| `opencode-model-router`                                |                                                         | [marco-jardim/opencode-model-router](https://github.com/marco-jardim/opencode-model-router/releases) |                                                                                                                         |
| `python3Packages.dukpy`                                | [#567590](https://github.com/NixOS/nixpkgs/pull/567590) | [amol-/dukpy](https://github.com/amol-/dukpy/releases)                                               | [python:dukpy](https://repology.org/project/python:dukpy)                                                               |
| `python3Packages.markdown-to-confluence`               | [#567590](https://github.com/NixOS/nixpkgs/pull/567590) | [hunyadi/md2conf (tags)](https://github.com/hunyadi/md2conf/tags)                                    | [python:markdown-to-confluence](https://repology.org/project/python:markdown-to-confluence)                             |
| `python3Packages.pyobjc-framework-SystemConfiguration` | [#567590](https://github.com/NixOS/nixpkgs/pull/567590) | [ronaldoussoren/pyobjc](https://github.com/ronaldoussoren/pyobjc/releases)                           | [python:pyobjc-framework-systemconfiguration](https://repology.org/project/python:pyobjc-framework-systemconfiguration) |
| `python3Packages.pypac`                                | [#567590](https://github.com/NixOS/nixpkgs/pull/567590) | [carsonyl/pypac](https://github.com/carsonyl/pypac/releases)                                         | [python:pypac](https://repology.org/project/python:pypac)                                                               |
| `sonarqube-mcp-server`                                 |                                                         | [SonarSource/sonarqube-mcp-server](https://github.com/SonarSource/sonarqube-mcp-server/releases)     |                                                                                                                         |
| `teamcity-mcp`                                         |                                                         | [Daghis/teamcity-mcp](https://github.com/Daghis/teamcity-mcp/releases)                               |                                                                                                                         |

## Updating sources

`default.nix` remains the NUR entry point; the flake provides a development shell with `nvfetcher`.
The `nvfetcher.toml` configuration filters GitHub tags containing three-component numeric versions for bitbucket-mcp, dukpy, gnfinder, gnparser, pypac, markdown-to-confluence, mcp-atlassian and opencode-model-router, with the version preceded by `v` for bitbucket-mcp, gnfinder, gnparser, pypac, mcp-atlassian and opencode-model-router.
Prerelease tags can also match these filters.
TeamCity MCP uses tags prefixed with `teamcity-mcp-v`.
The generated `_sources/generated.nix` and `_sources/generated.json` must both be checked in.
PyObjC deliberately uses the version and source of nixpkgs' `pyobjc-core` instead.
The initial generated sources retain the previously packaged versions; newer tags may need packaging changes before they can be adopted.

The nvfetcher coverage pytest check treats every `.nix` file under `pkgs/` as a package definition.
By default, each `default.nix` uses its parent directory name as its source key; other files use their basename with underscores replaced by hyphens.
For packages that share a source or require multiple sources, add an `nvfetcher_sources.toml` next to their Nix files, with a `[packages]` table mapping each filename to a non-empty array of source keys.
Every source key must occur in both `nvfetcher.toml` and `_sources/generated.json`, and their inventories must match.
The PyObjC package is the only checked exception; its rationale is recorded in the test and above.
The check also requires `_sources/generated.nix` to exist, but does not evaluate Nix, establish that packages actually use their recorded sources, or verify that generated Nix and JSON contents agree.
Review source wiring, generated files and any non-package Nix files under `pkgs/` separately.

Update manually from the repository root:

```sh
nix develop path:. --command nvfetcher
git diff -- _sources
```

Review the resulting versions, hashes and upstream changes; an updated source may also need dependency, patch or test changes.
GitHub API rate limits can affect unauthenticated runs.
Run the checks and builds below, including on Linux and Darwin where available, before opening a pull request:

```sh
nix flake check path:. --show-trace
nix build path:.#dukpy path:.#gnfinder path:.#gnparser path:.#pypac path:.#markdown-to-confluence path:.#mcp-atlassian --no-link
```

The package builds run their configured tests.
On Darwin, also build `path:.#pyobjc-framework-SystemConfiguration`.
Check NUR evaluation with the same `nix-instantiate` command as `.github/workflows/build.yml`.
Add the generated files and any required package changes to the pull request; use a conventional commit message, for example `chore: update package sources`.
Updates are intentionally manual rather than granting a workflow write access.

## Development checks

Run the hooks configured in `prek.toml` in the development shell, which provides the pre-commit tools from the locked nixpkgs input.
CI uses the smaller `ci` shell, which contains the same tools.
Taplo is 0.10.0 (previously 0.9.3) and Prettier is 3.10.1 (previously 3.10.3).
Prettier runs directly, without the upstream wrapper's automatic Node plugin discovery; this repository does not use Prettier plugins:

```sh
nix develop path:. --command prek run --all-files
```

To install both the pre-commit and commit-message Git hooks, run `nix develop path:. --command prek install`.
Run Git commits from within `nix develop path:.` so the local hooks can find their tools.
The commit-message hook uses `committed` with the repository's staged configuration when run by `prek` during a commit.
Unlike the previous hook, it does not automatically exempt merge messages or autosquash messages whose underlying subject is not conventional.
It checks only the current message; it does not inspect commit history.
The generated `_sources/generated.nix` is excluded because nvfetcher rewrites it.
File basenames outside `pkgs/` must use underscores instead of dashes.
Files under `tests/` must have a `.py` extension, and all tests must use pytest.
