# NUR

[Nix User Repository (NUR)](https://github.com/nix-community/NUR) maintained by [attilaolah].

[attilaolah]: https://github.com/attilaolah

## Agent Deck

Build with `nix build path:.#agent-deck`.
Its tagged sources are tracked by nvfetcher alongside the other packages.

## Kubernetes MCP server

Build with `nix build path:.#kubernetes-mcp-server`.
Its tagged sources are tracked by nvfetcher alongside the other packages.

## GCF proxy

Build with `nix build path:.#gcf-proxy`.
Its tagged sources are tracked by nvfetcher alongside the other packages.

## Bosun

Build the tmux-native agent orchestrator with `nix build path:.#bosun`.
After updating its source, check whether its Cargo dependency hash also needs updating.
The nvfetcher configuration tracks Bosun's three-component `v`-prefixed GitHub tags.

## SonarQube MCP server

Build the unfree binary with `NIXPKGS_ALLOW_UNFREE=1 nix build --impure path:.#sonarqube-mcp-server`.
The wrapper uses `STORAGE_PATH`, defaulting to `sonarqube-mcp-server` under `XDG_STATE_HOME` or `~/.local/state`.
The nvfetcher configuration tracks four-component GitHub tags and downloads the corresponding published JAR.

## CodeRabbit CLI

Build the unfree binary with `NIXPKGS_ALLOW_UNFREE=1 nix build --impure path:.#coderabbit`.
The CLI is available for aarch64-darwin and x86_64-linux.
The Darwin release uses `darwin-arm64`, because the overlay's `mac-arm64` URL returned HTTP 404 for this version.
Update both manual CodeRabbit source versions in `nvfetcher.toml` together before regenerating the sources.

## GNfinder

The repository carries GNfinder from [nixpkgs PR 506865](https://github.com/NixOS/nixpkgs/pull/506865), updated to the latest release.
Build it with `nix build path:.#gnfinder` or run it with `nix run path:.#gnfinder -- --help`.

## Scientific name parser

The `gnparser` package is based on [nixpkgs PR 506869](https://github.com/NixOS/nixpkgs/pull/506869) and is available through NUR and the flake.
Build it with `nix build path:.#gnparser`, then run `./result/bin/gnparser --help`.

## Atlassian MCP server

The repository carries the package definitions from [nixpkgs PR 567590](https://github.com/NixOS/nixpkgs/pull/567590), together with their Python dependencies in a private Python package scope.
Build the server with [rom](https://github.com/manic-systems/rom):

```sh
rom build path:.#mcp-atlassian -- --no-link
```

The explicit `path:` flake reference also includes untracked local files.
A Git flake reference such as `.#mcp-atlassian` only includes files known to Git, so add new files first.
Older Nix versions may not recognise this repository's SHA-256 Git object format; use a recent Nix or the `path:` reference above if Git flake evaluation fails.

The `dukpy` and `markdown-to-confluence` commands are also available as flake packages.
The Python modules are exposed under `python3Packages` in the NUR expression; the PyObjC framework is available only on Darwin.

## Bitbucket MCP server

Build with `nix build path:.#bitbucket-mcp` or run with `nix run path:.#bitbucket-mcp -- --help`.

## TeamCity MCP server

Build with `nix build path:.#teamcity-mcp` or run with `nix run path:.#teamcity-mcp -- --help`.

## OpenCode model router

Build the plugin with `nix build path:.#opencode-model-router`.
The NUR package exposes its plugin directory through `passthru.plugin`.

## Catppuccin for foot

`catppuccin-foot` exposes the upstream Mocha theme directly at its store path, matching the original overlay's output layout.
Build it with `nix build path:.#catppuccin-foot`.
The source updater tracks the latest upstream commit and records its UTC commit date; review theme paths and output contents after updating.

## Catppuccin for fzf

`catppuccin-fzf` exposes the upstream Mocha theme directly at its store path, matching the original overlay's output layout.
Build it with `nix build path:.#catppuccin-fzf`.
The source updater tracks the latest upstream commit and records its UTC commit date; review theme paths and output contents after updating.

## Catppuccin for atuin

`catppuccin-atuin` exposes the upstream Mocha theme directly at its store path, matching the original overlay's output layout.
Build it with `nix build path:.#catppuccin-atuin`.
The source updater tracks the latest upstream commit and records its UTC commit date; review theme paths and output contents after updating.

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
