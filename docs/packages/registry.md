# Registry

The registry resolves version constraints, serves package metadata, and hosts package archives. The default is:

```text
https://picklescript.xyz/api
```

Override it in the manifest when using a private registry:

```toml
[registry]
default = "https://packages.example.test/api"
```

The URL must use HTTPS, except for a loopback host during local development. The client appends request paths to the configured base path, so `https://example.test/api` calls `https://example.test/api/packages/...`.

## Resolution

`pklc add` and `pklc update` build a constraint set from the manifest and from every dependency's own constraints, then query the registry for each package. The client intersects the returned version sets. A version must satisfy every constraint on that package.

Version selection is delegated to the registry. The client asks for versions matching a single constraint and takes the first returned entry that survives the intersection. The default registry returns versions newest first. If two packages require incompatible versions, resolution fails:

```text
error: no version of acme/json satisfies ^1.0.0, ^2.0.0
```

`--pre` includes prereleases. Without it, a prerelease is selected only when the constraint itself mentions a prerelease.

## Registry API

The client uses these endpoints. A compatible registry must serve them.

| Method and path | Purpose |
| --- | --- |
| `GET /packages?per_page=20&q=<query>` | Search |
| `GET /packages/<vendor>/<package>` | Package metadata |
| `GET /packages/<vendor>/<package>/versions?constraint=<c>&include_prerelease=true` | Versions matching one constraint; the `constraint` parameter is omitted for `*` |
| `POST /packages` | Submit a repository for publishing |

A version object has these fields:

| Field | Type | Required | Meaning |
| --- | --- | --- | --- |
| `version` | string | yes | Semantic version |
| `download_url` | string | yes | HTTPS URL of the archive |
| `integrity.sha256` | string | yes | 64 hexadecimal characters |
| `dependencies` | object | no | Map of `vendor/package` to constraint |
| `is_prerelease` | bool | no | Marks a prerelease |
| `tag` | string | no | Informational tag |

The client rejects a version without a valid SHA-256 pin, with a plaintext download URL, or with an invalid package identity. Integrity is verified against the downloaded bytes. A digest supplied in a response header is not used as a fallback.

## Search and info

```text
pklc search json
pklc info acme/json
```

`search` prints one line per result:

```text
acme/json 1.2.0 - JSON parser and serializer
```

`info` prints the fields present in the package metadata:

```text
package: acme/json
description: JSON parser and serializer
latest: 1.2.0
license: MIT
repository: https://github.com/acme/json
install: pklc add acme/json
```

Empty fields are omitted. Both commands require a project manifest, because the registry URL comes from it.

## Package archives

An archive is a ZIP file. `pklc` validates and extracts it in-process; no external `tar` is needed. The package manager is verified on Windows x64, Linux x86-64, and Linux AArch64.

After extraction, the package root must contain one of:

| Entry | Crate root |
| --- | --- |
| `<module>.pkl` | Package root |
| `lib.pkl` | Package root |
| `main.pkl` | Package root |
| `src/lib.pkl` | `src` |

`<module>` is the derived import name, for example `http_client` for `acme/http-client`. A package that contains none of these is rejected:

```text
error: package acme/json does not contain json.pkl, lib.pkl, main.pkl, or src/lib.pkl
```

Archive extraction rejects absolute paths and members that escape the install directory. The extracted tree is written under `.pickle/packages/<vendor>/<package>/<version>`, with a `.pickle-ok` marker that records the installed version.

The compiler sees the package through `.pickle/workspace.toml`, which maps the derived module name to the crate root. See [Modules](../language/modules.md) for import resolution.

## Errors

| Message | Cause |
| --- | --- |
| `could not reach the registry at <origin>` | Connection failure or timeout |
| `registry returned invalid JSON` | Response body is not JSON |
| `registry response has no versions list` | Missing `versions` array |
| `package <vendor>/<package> was not found` | HTTP 404 from metadata or versions |
| `registry returned HTTP <status>` | Any other non-2xx response |
| `archive integrity mismatch` | Downloaded bytes do not match the pinned digest |
| `refusing to download ... without a pinned sha256` | Missing or malformed integrity |

The client follows up to 8 redirects. A redirect from HTTPS to HTTP is refused, and credentials are stripped when a redirect changes origin. Downloads are capped at 256 MiB.

## Next

[Publishing](publishing.md) covers submission.
