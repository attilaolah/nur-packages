# NUR

[Nix User Repository (NUR)](https://github.com/nix-community/NUR) maintained by [attilaolah].

[attilaolah]: https://github.com/attilaolah

## Packages

| Package                                                | Upstream release                                                                                     | Repology                                                                                                                | nixpkgs                                                 |
| ------------------------------------------------------ | ---------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------- |
| `agent-deck`                                           | [asheshgoplani/agent-deck](https://github.com/asheshgoplani/agent-deck/releases)                     | [agent-deck](https://repology.org/project/agent-deck)                                                                   |                                                         |
| `bitbucket-mcp`                                        | [MatanYemini/bitbucket-mcp (tags)](https://github.com/MatanYemini/bitbucket-mcp/tags)                |                                                                                                                         |                                                         |
| `bosun`                                                | [yetidevworks/bosun](https://github.com/yetidevworks/bosun/releases)                                 | [bosun](https://repology.org/project/bosun)                                                                             |                                                         |
| `catppuccin-atuin`                                     | [catppuccin/atuin (commits)](https://github.com/catppuccin/atuin/commits/main)                       |                                                                                                                         |                                                         |
| `catppuccin-foot`                                      | [catppuccin/foot (commits)](https://github.com/catppuccin/foot/commits/main)                         |                                                                                                                         |                                                         |
| `catppuccin-fzf`                                       | [catppuccin/fzf (commits)](https://github.com/catppuccin/fzf/commits/main)                           |                                                                                                                         |                                                         |
| `coderabbit`                                           | [cli.coderabbit.ai](https://cli.coderabbit.ai/releases/latest/VERSION)                               | [coderabbit](https://repology.org/project/coderabbit)                                                                   |                                                         |
| `gcf-proxy`                                            | [blackwell-systems/gcf-proxy](https://github.com/blackwell-systems/gcf-proxy/releases)               |                                                                                                                         |                                                         |
| `gnfinder`                                             | [gnames/gnfinder](https://github.com/gnames/gnfinder/releases)                                       | [gnfinder](https://repology.org/project/gnfinder)                                                                       | [#506865](https://github.com/NixOS/nixpkgs/pull/506865) |
| `gnparser`                                             | [gnames/gnparser](https://github.com/gnames/gnparser/releases)                                       |                                                                                                                         | [#506869](https://github.com/NixOS/nixpkgs/pull/506869) |
| `kubernetes-mcp-server`                                | [containers/kubernetes-mcp-server](https://github.com/containers/kubernetes-mcp-server/releases)     | [kubernetes-mcp-server](https://repology.org/project/kubernetes-mcp-server)                                             |                                                         |
| `mcp-atlassian`                                        | [sooperset/mcp-atlassian](https://github.com/sooperset/mcp-atlassian/releases)                       | [mcp-atlassian](https://repology.org/project/mcp-atlassian)                                                             | [#567590](https://github.com/NixOS/nixpkgs/pull/567590) |
| `opencode-model-router`                                | [marco-jardim/opencode-model-router](https://github.com/marco-jardim/opencode-model-router/releases) |                                                                                                                         |                                                         |
| `python3Packages.dukpy`                                | [amol-/dukpy](https://github.com/amol-/dukpy/releases)                                               | [python:dukpy](https://repology.org/project/python:dukpy)                                                               | [#567590](https://github.com/NixOS/nixpkgs/pull/567590) |
| `python3Packages.flask-executor`                       | [Flask-Executor (PyPI)](https://pypi.org/project/Flask-Executor/)                                    | [python:flask-executor](https://repology.org/project/python:flask-executor)                                             |                                                         |
| `python3Packages.geojson-pydantic`                     | [developmentseed/geojson-pydantic](https://github.com/developmentseed/geojson-pydantic/releases)     | [python:geojson-pydantic](https://repology.org/project/python:geojson-pydantic)                                         |                                                         |
| `python3Packages.markdown-to-confluence`               | [hunyadi/md2conf (tags)](https://github.com/hunyadi/md2conf/tags)                                    | [python:markdown-to-confluence](https://repology.org/project/python:markdown-to-confluence)                             | [#567590](https://github.com/NixOS/nixpkgs/pull/567590) |
| `python3Packages.pygeofilter`                          | [geopython/pygeofilter](https://github.com/geopython/pygeofilter/releases)                           | [python:pygeofilter](https://repology.org/project/python:pygeofilter)                                                   |                                                         |
| `python3Packages.pygeoif`                              | [cleder/pygeoif](https://github.com/cleder/pygeoif/releases)                                         | [python:pygeoif](https://repology.org/project/python:pygeoif)                                                           |                                                         |
| `python3Packages.pyobjc-framework-SystemConfiguration` | [ronaldoussoren/pyobjc](https://github.com/ronaldoussoren/pyobjc/releases)                           | [python:pyobjc-framework-systemconfiguration](https://repology.org/project/python:pyobjc-framework-systemconfiguration) | [#567590](https://github.com/NixOS/nixpkgs/pull/567590) |
| `python3Packages.pypac`                                | [carsonyl/pypac](https://github.com/carsonyl/pypac/releases)                                         | [python:pypac](https://repology.org/project/python:pypac)                                                               | [#567590](https://github.com/NixOS/nixpkgs/pull/567590) |
| `python3Packages.types-pexpect`                        | [types-pexpect (PyPI)](https://pypi.org/project/types-pexpect/)                                      |                                                                                                                         |                                                         |
| `sonarqube-mcp-server`                                 | [SonarSource/sonarqube-mcp-server](https://github.com/SonarSource/sonarqube-mcp-server/releases)     |                                                                                                                         |                                                         |
| `teamcity-mcp`                                         | [Daghis/teamcity-mcp](https://github.com/Daghis/teamcity-mcp/releases)                               |                                                                                                                         |                                                         |

## Updating sources

Package sources are managed with `nvfetcher` and checked in under `_sources/`.
From the Nix development shell (`nix develop path:.`), update and verify sources with:

```sh
nvfetcher
git diff -- _sources
nix flake check path:. --show-trace
prek run --all-files
pytest
```
