## Contributing

Contributions to PickleScript are welcome! Whether you're fixing bugs, improving existing features, adding new functionality, or improving documentation, every contribution is appreciated.

Please keep contributions focused, follow the existing coding conventions, and ensure your changes are properly tested before submitting a pull request.

If you're planning a major change, consider opening an issue first to discuss the proposed approach.

## Portability checks

`.github/workflows/portability.yml` runs nightly and on demand. It builds the
compiler from the pinned seed on Windows x64, cross-builds the Linux x64,
AArch64 and riscv64 compilers, then runs focused compiler tests and the runtime
lane on Windows x64, Linux x64 and native AArch64. The riscv64 job runs the
compiler under `qemu-riscv64` and checks the output of a built program.

The workflow is advisory and is not a required check. Local validation on the
merge tree remains the gate. The AArch64 job runs on real hardware; qemu still
proves output parity only, never speed.

## CLI command shape

Command functions live in `cli/` and return an `int` exit code. Keep the setup
of a command flat: bind each optional step once with
`let value = match (step) { case some(v) -> v case none -> { return 1 } }` and
use the bound value afterwards. A setup pyramid of two or more nested `match`
levels in a `run*` function is a review failure. The package commands share
`ProjectContext` and `projectContextOrError()` in `cli/pkg/package.pkl` for the
project plus registry lookup; reuse them instead of repeating the ladder.

## Versioning and releases

PickleScript follows [Semantic Versioning 2.0.0](https://semver.org/spec/v2.0.0.html).
The version has exactly one source of truth: `compiler/version.pkl`. The CLI
`--version` output and the package manager's `User-Agent` read that constant;
do not hard-code a version anywhere else.

- Release versions use `MAJOR.MINOR.PATCH`.
- Development versions use a pre-release identifier such as `0.2.0-dev.1`.
  They are not tagged or published.
- Releases are annotated tags named `v<version>`, for example `v0.1.0`.
- Record user-visible changes in `CHANGELOG.md` under `Unreleased`.

To cut a release:

1. Move the `Unreleased` entries into a new version section with the release
   date.
2. Set `VERSION` in `compiler/version.pkl` to the release version.
3. Run `tools\release\release_evidence.ps1`. It checks the self-host seed pin,
   builds the compiler from the seed, compares two compiler generations, runs
   the compiler and runtime lanes, the pickle lane, cross-builds the three
   Linux targets, runs each host compiler on its target when one is reachable,
   and checks benchmark parity. It writes `EVIDENCE.txt` beside the artifacts
   and fails closed. `-SkipBuild` gates an existing compiler instead of
   building one, and `-RemoteHost` with `-RemoteKey` runs the non-native host
   compilers over SSH. Without a remote host the file records qemu parity as
   not run rather than claiming it.
4. Build the distribution and run
   `tools\release\release_manifest.ps1 -Dir <dist> -Strict -SignKey <ed25519-key.pem>`.
   This writes `PROVENANCE.txt` (full commit SHA, platform, seed pin),
   `SHA256SUMS.txt` over every file, and an OpenSSL Ed25519 signature. A dirty
   tracked tree, an unpinned seed, or a missing key is refused. Verify a
   downloaded tree with `tools\release\release_manifest.ps1 -Dir <dist> -Verify
   -PublicKey <ed25519-key.pub> -Strict`.
5. Set `SOURCE_DATE_EPOCH` to the commit time and pack the tree with
   `tools\release\release_package.ps1 -Dir <dist> -Out <dist>.zip`. The script
   sorts the entries, stamps one fixed time on every file, and marks the
   executable members 0755, so two clean builds of the tree produce the same
   zip hash. Run the manifest first, so `PROVENANCE.txt` and the checksums are
   inside the archive.
6. Commit as `chore(release): v<version>`, create the annotated tag
   `v<version>`, and push the commit and tag. Publish the archives,
   `SHA256SUMS.txt` and `SHA256SUMS.txt.sig` next to the tag.
