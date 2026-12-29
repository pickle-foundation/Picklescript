# Packages

A package project is any directory tree with a `picklescript.toml` at its root. The package manager resolves dependencies, downloads archives, installs them under `.pickle/packages`, and generates the crate map the compiler reads. It does not build or publish code by itself.

Package commands are verified on Windows x64, Linux x86-64, and Linux AArch64 (locally under `qemu-aarch64`, natively in GitHub Actions). Archive extraction runs in-process, so no external `tar` is needed, and registry traffic uses TLS on every supported platform.

`pklc new` creates a source directory with a `main.pkl` and a `picklescript.toml` naming the package `your-vendor/<name>` at version `0.1.0`, with the default registry public key pinned. Replace the placeholder vendor before publishing, and add dependencies to that manifest when the project needs them.

## Project root

Every package command starts at the current directory and walks upward to the nearest `picklescript.toml`. That directory is the project root. Commands fail with:

```text
error: no picklescript.toml found in this directory or any parent
```

when no manifest is present.

## Workflow

```text
pklc add acme/json@^1.2.0
pklc install
pklc update
pklc remove acme/json
pklc list
```

| Command | Effect |
| --- | --- |
| `pklc add <vendor/package>[@constraint] [--pre] [--force]` | Add the dependency, resolve the full graph, install it, write the lockfile and workspace map, then update the manifest |
| `pklc install [--force]` | Install the versions already recorded in `picklescript.lock` |
| `pklc update [--pre] [--force]` | Resolve again within the manifest constraints and rewrite the lockfile |
| `pklc remove <vendor/package>` | Remove the dependency, resolve the remaining graph, and prune install directories that are no longer reachable |
| `pklc list` | Print locked packages, one per line |
| `pklc info <vendor/package>` | Print registry metadata |
| `pklc search <query>` | Search the registry |
| `pklc publish [--repo <url>]` | Submit the repository URL for review |

`--pre` allows prerelease versions. `--force` bypasses the install marker and the cached archive and downloads again.

Aliases: `i` for `install`, `upgrade` for `update`, `rm` and `uninstall` for `remove`, `ls` for `list`, `show` for `info`, `find` for `search`.

## Importing a package

An installed package is imported under a derived module name, not under its vendor path:

```pkl
import { Client } from http_client
```

For a package named `acme/http-client`, the module name is the package segment lowercased with every character outside `a-z`, `0-9`, and `_` replaced by `_`. `acme/http-client` becomes `http_client`. A leading digit gets a leading underscore. Two dependencies that map to the same module name are rejected.

## Generated files

| Path | Purpose |
| --- | --- |
| `picklescript.lock` | Resolved versions, download URLs, SHA-256 digests, and the dependency graph |
| `.pickle/packages/<vendor>/<package>/<version>` | Extracted package archives |
| `.pickle/cache/archives/<vendor>/<package>/<version>.zip` | Downloaded archives |
| `.pickle/registry` | Registry metadata cache |
| `.pickle/workspace.toml` | Compiler-visible crate map generated from the lockfile |

Commit `picklescript.toml` and `picklescript.lock`. Ignore `.pickle/`.

## Pages

| Page | Contents |
| --- | --- |
| [Manifest](manifest.md) | `picklescript.toml` sections, naming rules, and constraints |
| [Lockfile](lockfile.md) | Generated lock format and install behavior |
| [Registry](registry.md) | Default registry, resolution, and package layout |
| [Publishing](publishing.md) | Submission workflow and token handling |

## Next

Start with the [manifest](manifest.md).
