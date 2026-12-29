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
| `manifest` | string | when keys are pinned | JSON version manifest covered by `signature` |
| `signature` | string | when keys are pinned | 128 lowercase hex characters, Ed25519 over the exact `manifest` bytes |
| `key_id` | string | when keys are pinned | First 16 hex characters of SHA-256 over the raw 32-byte public key |

The client rejects a version without a valid SHA-256 pin, with a plaintext download URL, or with an invalid package identity. Integrity is verified against the downloaded bytes. A digest supplied in a response header is not used as a fallback.

## Signed metadata

When the project manifest pins keys in `[registry] public_keys`, every registry metadata response (`GET /packages`, package metadata, and versions) must carry:

| Header | Meaning |
| --- | --- |
| `X-Pickle-Signature` | 128 hex characters, Ed25519 over the exact response body bytes |
| `X-Pickle-Key-Id` | Key id selecting one of the pinned keys |

Each version object must also carry `manifest`, `signature`, and `key_id`; the manifest is a JSON string with the version fields (`version`, `download_url`, `integrity`, `dependencies`, `is_prerelease`, `tag`), and `signature` is Ed25519 over the exact manifest string bytes. Missing or invalid signatures fail closed with `registry metadata signature missing`, `registry metadata signature is invalid`, `registry manifest signature missing`, or `registry manifest signature is invalid`. Pin both keys during a rotation overlap window; a response signed by any pinned key verifies, and a retired key fails as soon as it leaves the list.

### PickleScript registry key

The public registry at `https://picklescript.xyz/api` serves its current signing key at `/api/registry/key`:

```text
key_id: 9a0a8210992c7ba2
public_key: 3f75b907a8c0d524c1f6f4d07a71633a624c1b332e5234724984e4c06cc0edd3
```

Paste the `public_key` value into `[registry] public_keys` to require signed metadata and package archives. `pklc new` writes the current default registry key into a new project manifest. During a key rotation, pin both the old and new public keys; each response's `X-Pickle-Key-Id` and each version manifest's `key_id` select which key signed it. Retire the old key once every response and archive has moved to the new one.

Package archives from a signed registry also contain `pickle-manifest.json` and a raw 64-byte `pickle-manifest.sig` at the archive root. The manifest names the package, version, module, and every file with its SHA-256:

```json
{
  "name": "acme/json",
  "version": "1.2.0",
  "module": "json",
  "files": { "json.pkl": "sha256=..." }
}
```

Install verifies the manifest signature with the pinned key, checks every listed file hash, and refuses unlisted files, a mismatched manifest identity, or a bad lockfile reference. `pklc verify <archive>` and `pklc verify --installed <vendor/package>` perform the same checks offline. Private-key signing stays in release tooling; `tools/release/sign_package.py` writes package manifests and prints registry response signature headers.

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
| `registry metadata signature missing` | A pinned key is configured but the response has no signature header |
| `registry metadata signature is invalid` | The response signature does not verify with any pinned key |
| `registry manifest signature missing` | A pinned key is configured but a version object has no manifest signature |
| `registry manifest signature is invalid` | The version manifest signature does not verify with any pinned key |
| `package manifest signature is missing or invalid` | A package archive manifest signature does not verify |
| `hash mismatch for <file>` | A manifest-listed file does not match its pinned hash |
| `unlisted file in package` | The package directory or archive contains a file the manifest does not list |

The client follows up to 8 redirects. A redirect from HTTPS to HTTP is refused, and credentials are stripped when a redirect changes origin. Downloads are capped at 256 MiB.

## Next

[Publishing](publishing.md) covers submission.
