# Manifest

`picklescript.toml` declares the package identity, optional path overrides, the registry, dependencies, and workspace members. The reader is a line-oriented parser for a TOML subset, not a general TOML implementation.

## Complete example

```toml
[package]
name = "acme/tools"
version = "0.1.0"
repository = "https://github.com/acme/tools"

[paths]
packages = ".pickle/packages"
cache = ".pickle/cache"
registry = ".pickle/registry"

[registry]
default = "https://picklescript.xyz/api"
public_keys = ["<64 lowercase hex characters>"]

[dependencies]
"acme/json" = "^1.2.0"
"acme/http-client" = [">=0.3.0", "<0.4.0"]

[workspace]
members = [
    { name = "app", path = "app" },
    { name = "shared", path = "shared" },
]
```

Every section is optional. A manifest with only `[package]` is valid and has no dependencies.

## `[package]`

| Key | Type | Meaning |
| --- | --- | --- |
| `name` | string | Package identity as `vendor/package` |
| `version` | string | Three-part semantic version |
| `repository` | string | Source repository URL, used by `pklc publish` |

### Package names

A name is exactly two segments separated by one `/`. Both segments may contain ASCII letters, digits, `.`, `-`, and `_`. A segment cannot start with `.` or `-`, and cannot contain a path separator, whitespace, or a quote. The name is used to build an install path, so `..` and absolute paths are rejected.

Registry names are lowercase by convention, but the parser accepts uppercase. The derived import name is always lowercased.

### Versions

A version is `major.minor.patch` with three numeric parts, optionally followed by `-prerelease` and `+build`:

```text
1.2.3
0.3.0-dev.1
1.0.0+build.7
```

The allowed characters are ASCII letters, digits, `.`, `-`, and `+`. Each numeric part must be non-empty and decimal. A version longer than 128 characters is rejected.

### Repository

`repository` is a URL. When `pklc publish` has no `--repo` argument, this value is used. If it is absent, the command falls back to the `origin` remote of the local Git checkout.

## `[paths]`

| Key | Default | Meaning |
| --- | --- | --- |
| `packages` | `.pickle/packages` | Extracted dependency root |
| `cache` | `.pickle/cache` | Download cache |
| `registry` | `.pickle/registry` | Registry metadata cache |

Paths are resolved relative to the project root. They must stay inside the project. A manifest that points any of them outside the root is rejected before a command writes or deletes anything:

```text
error: package paths in picklescript.toml must stay inside the project
```

## `[registry]`

| Key | Default | Meaning |
| --- | --- | --- |
| `default` | `https://picklescript.xyz/api` | Registry API base URL |
| `public_keys` | none | Pinned Ed25519 public keys for signed registry metadata and package manifests |

The URL must parse and must use HTTPS. Plain HTTP is accepted only for a loopback host (`127.0.0.1`, `localhost`, or `::1`), which is useful for a local registry during development. Any other plaintext registry is rejected:

```text
error: registry must use https: http://example.test/api
```

A trailing slash is accepted. Requests use a 30 second timeout.

`public_keys` is an array of raw 32-byte Ed25519 public keys as 64 lowercase hexadecimal characters. When the list is non-empty, registry metadata responses must carry a valid `X-Pickle-Signature` and `X-Pickle-Key-Id`, and each version must carry a signed manifest. Pin both the old and new key during a rotation window; once the overlap ends, remove the retired key. `pklc verify` uses the same pinned key list unless `--key` supplies one explicitly. A key id is the first 16 hex characters of SHA-256 over the raw 32-byte public key.

## `[dependencies]`

Each entry maps a package name to a version constraint:

```toml
[dependencies]
"acme/json" = "^1.2.0"
```

Quotes around the key are optional unless the name contains `/` or another character that would confuse the parser. The value may be a quoted string or a bare token.

An array value is joined with `, ` into one constraint. These are equivalent:

```toml
"acme/http-client" = [">=0.3.0", "<0.4.0"]
"acme/http-client" = ">=0.3.0, <0.4.0"
```

### Constraint syntax

A constraint is a comma or whitespace separated conjunction of terms. Every term must hold.

| Form | Meaning |
| --- | --- |
| `*` or empty | Any version |
| `1.2.3` or `=1.2.3` | Exactly `1.2.3` |
| `>=1.2.0` | At least `1.2.0` |
| `>1.2.0` | Greater than `1.2.0` |
| `<=1.2.0` | At most `1.2.0` |
| `<1.2.0` | Less than `1.2.0` |
| `^1.2.0` | Compatible release: `>=1.2.0` and the same major version |
| `~1.2.0` | `>=1.2.0` and the same major and minor version |

`^` follows the usual major-zero rules: `^0.2.0` allows `0.2.x`, and `^0.0.3` allows only `0.0.3`.

The manifest validator accepts only ASCII letters, digits, `.`, `-`, `+`, `^`, `~`, `<`, `>`, `=`, `*`, `|`, `,`, space, and tab. The `|` character is accepted by the validator but is not an OR operator in the local comparator. Use comma-separated terms for conjunctions.

A bare `pklc add acme/json` resolves with `*` and writes `^<resolved version>` into the manifest, so the manifest and lockfile agree on the next install.

### Prereleases

`--pre` with `add` or `update` allows prereleases during resolution. Without it, a prerelease is excluded unless the constraint itself contains a `-`. A lockfile entry pinned to a prerelease can still be checked against the manifest; `^` and `~` ranges reject a prerelease when their bound is a release.

## `[workspace]`

`members` is an array of inline tables with a `name` and a `path`:

```toml
[workspace]
members = [
    { name = "app", path = "app" },
    { name = "shared", path = "shared" },
]
```

The compiler treats each member name as a crate root. `import { helper } from shared` resolves to `shared/lib.pkl`, `shared/main.pkl`, or `shared/shared.pkl`, in that order, then to a module inside the directory.

Workspace member names cannot collide with the module name of an installed package. A dependency that maps to a workspace name is rejected:

```text
error: package acme/shared maps to module `shared`, which collides with a workspace member
```

The `name` and `path` keys are extracted from the member lines; the package manager does not need the rest of the table. Keep each member on one line.

## Supported TOML subset

The manifest reader supports:

- Section headers such as `[package]` and `[dependencies]`.
- `key = value` lines with basic (`"..."`) or literal (`'...'`) strings.
- Bare values, trimmed as written.
- Single-line arrays of strings.
- Inline tables in `[workspace] members`, scanned for `name = "..."`.
- `#` comments to the end of a line.
- CRLF and LF line endings. The writer preserves the existing style.

It does not support multi-line strings, arrays of tables, nested tables, numeric or boolean values with TOML semantics, dotted keys, or escape sequences beyond `\n`, `\t`, `\r`, `\"`, and `\\`. A key with no `=` is ignored. An unknown section is ignored.

Because the parser is line-oriented, keep one key per line and do not wrap dependency values across lines.

## Next

[Lockfile](lockfile.md) covers the generated resolution record.
