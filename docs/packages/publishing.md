# Publishing

`pklc publish` submits a repository URL to the registry. It does not upload an archive. The registry reviews the repository, builds the package, and makes a version available after approval.

## Command

```text
pklc publish [--repo <url>]
```

The project must have a `picklescript.toml`. The command runs from the project root, or from any directory below it. Publishing is available wherever the package manager is: Windows x64, Linux x86-64, and Linux AArch64.

## Repository URL

The URL is chosen in this order:

1. The `--repo` argument.
2. `[package].repository` in the manifest.
3. The `origin` remote of the local Git checkout.

A GitHub SSH remote such as `git@github.com:acme/tools.git` is converted to `https://github.com/acme/tools.git`. An HTTPS GitHub remote is used as written. Other remotes are used as returned by Git.

If no URL is found:

```text
error: no repository URL; set [package].repository or pass --repo
```

## Token

Publishing needs an API token with the `publish` ability. The token is read from:

1. The `PICKLE_TOKEN` environment variable.
2. `.pickle/token` in the project root.

The file is trimmed, so a trailing newline is fine. Keep `.pickle/` out of version control; the token file lives there.

Without a token, the command prints manual submission instructions and exits 1:

```text
Publishing is repository-based and reviewed by the registry.
Open https://picklescript.xyz/packages/submit and submit:
  https://github.com/acme/tools

For a non-interactive submission, write an API token with the
`publish` ability to .pickle/token or set PICKLE_TOKEN.
```

## Request

With a token, the client sends:

```text
POST <registry>/packages
Authorization: Bearer <token>
Content-Type: application/json
Accept: application/json

{"repository":"https://github.com/acme/tools"}
```

The response is JSON. The command prints the fields that are present:

```text
submitted: pending
package: acme/tools
url: https://picklescript.xyz/packages/acme/tools
```

`status` is registry-defined. `pending` means the submission is queued for review. A non-2xx response prints the registry's error message when the body contains one, otherwise the HTTP status.

## Review

The client submits a URL and nothing else. It does not upload source, build the package, or check that the repository contains a manifest. The registry owns the review and the build, so a submission that returns an HTTP success can still be rejected later. The printed `status` field reports the registry's state for the submission.

Before submitting, make sure the manifest has a valid `[package].name` and `[package].version`, and that the repository contains the source at the version being published.

## Versioning

Publishing a new version means changing `[package].version` in the manifest, committing it, and running `pklc publish` again. The repository must contain the manifest for the version being published. A prerelease version such as `0.3.0-dev.1` is a distinct version string.

## Next

[Standard library](../stdlib/README.md) is the module reference.
