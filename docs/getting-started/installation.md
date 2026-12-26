# Installation

PickleScript ships as source plus a committed bootstrap compiler. You do not need Rust, Cargo, a C toolchain, or network access to build the Windows compiler.

## Requirements

- Windows 10 or later on x86-64 for the reference build.
- PowerShell 5.1 or later.
- About 200 MB of free disk space for the build output and caches.

The bootstrap compiler is `tools\diff\selfhost\seed.exe`. It is a Windows x86-64 executable.

## Build the Windows compiler

From the repository root:

```text
powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1
```

The script writes `dist\pklc.exe`. The first build takes a few minutes because the seed compiles the compiler, runtime, and standard library from source. Later builds reuse the same source and are faster.

Choose another output directory with `-OutDir`:

```text
powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1 -OutDir C:\tools\pickle
```

The development build resolves `runtime/` and `stdlib/` from the checkout, so keep the repository available. A release build carries those modules as a verified internal stdlib image and does not extract source files. Set `PKL_STDLIB_SOURCE=1` to force a source-based build against the checkout.

The same compiler also emits native libraries. See [Native libraries and C interop](../language/interop.md) for the `--dll` and `--so` build modes.

### Build with the seed directly

If you do not want to use the script:

```text
New-Item -ItemType Directory -Force dist | Out-Null
tools\diff\selfhost\seed.exe cli\pklc.pkl picklescript.toml dist\pklc.exe
dist\pklc.exe --version
```

The seed takes a source file, a historical placeholder, and an output path. The middle argument is ignored. The compiler lowers the whole import closure into one image, so there is no runtime archive to pass. `picklescript.toml` is a convenient existing file for that slot.

## Put `pklc` on your PATH

Add the directory that contains `pklc.exe` to `PATH`, or call it by full path. To check the installation:

```text
pklc --version
pklc help
```

Expected version for this documentation:

```text
pickle 0.4.2
```

## Linux x86-64

The Linux compiler is a native ELF executable with the same command set as the Windows build. It supports `run`, `build`, `check`, `new`, `test`, `doctor`, `clean`, the package commands, and the diagnostics (`lex`, `ir`, `irx`, `explain`, `history`, `builds`). The same sources build the compiler on Linux, and the Linux compiler can rebuild itself.

Build it on a Windows machine with the Windows compiler:

```text
dist\pklc.exe build --target linux -o pklc cli\pklc.pkl
```

Copy `pklc` into the checkout, make it executable, and build a program:

```text
chmod +x pklc
./pklc build hello.pkl -o hello
./hello
```

The development build resolves `runtime/` and `stdlib/` from the checkout, so keep `pklc` in the checkout root (or use a release build with the embedded stdlib image). The program it produces is a freestanding ELF executable and does not need a PickleScript installation at runtime.

Networking, including DNS resolution and TLS, is available on Linux x86-64. Programs that import `std.tls` build and run for this target, including HTTPS registry traffic.

## Linux AArch64

Build the cross compiler on Windows:

```text
dist\pklc.exe build --target linux-arm64 -o pklc-arm64 cli\pklc.pkl
```

Then use it to build an AArch64 program:

```text
qemu-aarch64 ./pklc-arm64 build --target linux-arm64 -o hello-arm64 hello.pkl
qemu-aarch64 ./hello-arm64
```

The AArch64 build exposes the same commands and behavior as the x86-64 and Windows builds, including `run`, `test`, the package commands, TLS, and archive extraction. Development builds keep the compiler in the checkout like the x86-64 development build; release builds carry the embedded stdlib image, and the programs they produce are self-contained. AArch64 is exercised locally under `qemu-aarch64`, and the compiler and runtime lane run natively on GitHub Actions ARM64 runners. There is no native ARM64 timing baseline, so treat performance claims as unmeasured.

## Linux riscv64

Any host compiler can cross-build a riscv64 program:

```text
dist\pklc.exe build --target linux-riscv64 -o hello-riscv64 hello.pkl
qemu-riscv64 ./hello-riscv64
```

The output is a freestanding RV64GC ELF64 executable with the same runtime and syscall layer as the other Linux targets. `--so` writes a riscv64 shared object with the same `.pki` and `.h` sidecars as the other targets.

riscv64 is exercised under `qemu-riscv64` only. There is no riscv64 hardware in the test loop, and the test host has no riscv64 loader to open a shared object, so treat both artifacts as cross-compilation output for testing rather than a supported production platform.

Each release also ships a riscv64 host compiler archive. It is built the same way and is checked under `qemu-riscv64`; it is not a production platform and there is no native riscv64 speed claim.

## Verify a release

A release archive ships with `SHA256SUMS.txt`, `SHA256SUMS.txt.sig`,
`PROVENANCE.txt`, and the Ed25519 public key. The signature covers the checksum
manifest, and the manifest covers `PROVENANCE.txt`.

Verify the signature against the public key shipped in the archive (the same
key is published in the repository), then check the files:

```text
openssl pkeyutl -verify -pubin -inkey release-ed25519.pub.pem ^
    -rawin -in SHA256SUMS.txt -sigfile SHA256SUMS.txt.sig
sha256sum -c SHA256SUMS.txt
```

On Windows, compare the entries with `Get-FileHash -Algorithm SHA256`.
`PROVENANCE.txt` records the version, full commit, build host, build flags, the seed pin, the stdlib image hash (`stdlib-image-sha256`), and any `.pki` or `.h` sidecar hashes.
A failed signature or a hash mismatch means do not run the binary.

The compiler can perform the same check offline without OpenSSL:

```text
pklc verify .
pklc verify release.zip
pklc verify --installed acme/json
```

`pklc verify` uses the built-in release public key unless the project pins `[registry] public_keys` or `--key <file>` supplies a PEM or raw 64-hex key. It verifies signed release manifests, signed package manifests, archives, and installed packages, and rejects tampered or unlisted files.

## Verify the checkout

The repository includes a fast battery that rebuilds the test drivers and runs the compiler and runtime suites:

```text
powershell -NoProfile -ExecutionPolicy Bypass -File tools\battery_lite.ps1
```

A full run takes roughly 15 to 20 minutes on a desktop. It needs no network access.

## Troubleshooting

| Symptom | Cause and fix |
| --- | --- |
| `build.ps1` cannot find the seed | Run it from the repository root, or pass the correct checkout path. |
| `pklc: source file not found` | The path is resolved from the current directory. Use an absolute path or `cd` to the project root. |
| A program works with `run` but the built executable cannot find a file | Relative paths are resolved against the process working directory, not the source file. Pass absolute paths or set the working directory. |
| The compiler reports a codegen error on a generic class | Generic classes are not fully lowered. Use a concrete class or a generic function. See [Limitations](../language/limitations.md). |

## Next

[Your first program](first-program.md)
