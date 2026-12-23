# NUR

[Nix User Repository (NUR)](https://github.com/nix-community/NUR) maintained by [attilaolah].

[attilaolah]: https://github.com/attilaolah

## Atlassian MCP server

The repository carries the package definitions from
[nixpkgs PR 567590](https://github.com/NixOS/nixpkgs/pull/567590), together
with their Python dependencies in a private Python package scope. Build the
server with [rom](https://github.com/manic-systems/rom):

```sh
rom build "path:$PWD#mcp-atlassian" -- --no-link
```

The explicit `path:` flake reference also includes untracked local files. A
Git flake reference such as `.#mcp-atlassian` only includes files known to
Git, so add new files first. Older Nix versions may not recognise this
repository's SHA-256 Git object format; use a recent Nix or the `path:`
reference above if Git flake evaluation fails.

The `dukpy` and `markdown-to-confluence` commands are also available as
flake packages. The Python modules are exposed under `python3Packages` in
the NUR expression; the PyObjC framework is available only on Darwin.
