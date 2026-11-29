# Picklescript

Picklescript is a self-hosted programming language and toolchain. This repository contains the Picklescript compiler, CLI, and runtime implementation (Picklescript-only).

For the legacy Rust bootstrap compiler, see [Picklescript-Legacy-Compiler](https://github.com/pickle-foundation/Picklescript-Legacy-Compiler).

## Build

The compiler is self-hosted. The committed seed at
`tools\diff\selfhost\seed.exe` is the bootstrap compiler, so no Rust
toolchain, cargo, or network access is required.

Build the Windows x86-64 CLI with the helper script:

```
powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1
```

This writes `dist\pklc.exe`. Use `-OutDir <path>` to choose another output
directory. The first build takes a few minutes because the seed compiles the
compiler and runtime from source. This is a development build: it resolves
`runtime\` and `stdlib\` from this checkout, so keep the checkout available.
The single-file release artifact is produced by the release build.

Or invoke the seed directly:

```
New-Item -ItemType Directory -Force dist | Out-Null
tools\diff\selfhost\seed.exe cli\pklc.pkl picklescript.toml dist\pklc.exe
dist\pklc.exe --version
```

The seed takes the source file, a historical placeholder, and the output path.
The middle argument is ignored: the compiler lowers the whole import closure
into one image, so there is no runtime archive to pass. `picklescript.toml` is
a convenient existing file for that slot.

To build the full set of test and development drivers:

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\selfhost.ps1 -Seed tools\diff\selfhost\seed.exe
```

This writes the drivers to `tools\diff\port`.

## Targets

`pklc build` accepts `--target win` (PE/COFF, x86-64), `--target linux`
(ELF, x86-64), and `--target linux-arm64` (ELF, AArch64). The committed seed
and `build.ps1` are Windows x86-64. Linux x86-64 is verified on Ubuntu;
AArch64 is verified under `qemu-aarch64` only. See `CHANGELOG.md` for the
current verification status.

## Layout

- `compiler/` - the self-hosted Picklescript compiler: lexer, resolver, checker, x86-64 and AArch64 back ends, PE/COFF and ELF linkers.
- `runtime/` - the runtime sources: GC engine, shadow registry, platform backends, box/math/mapping helpers.
- `cli/` - the command-line drivers (build, run, test, cross-build).
- `stdlib/` - the standard library.
- `tools/` - the qualification batteries and the self-host genesis seed (`tools/diff/selfhost/seed.exe`, committed).

## Verify a fresh clone

Everything needed to build and test the toolchain ships in this repository - no Rust
toolchain and no network access:

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\battery_lite.ps1
```

This rebuilds the test drivers from the committed seed, then runs the compiler
corpus (`tests/compiler/*_test.pkl`, 29 modules) and the full runtime assert
suite (`tests/runtime/*_test.pkl`, 52 modules).
Warm wall time is roughly 15-20 minutes on a plain desktop.

## Build a test driver by hand

```
New-Item -ItemType Directory -Force tools\diff\port | Out-Null
tools\diff\selfhost\seed.exe cli\test.pkl picklescript.toml tools\diff\port\pklc_test.exe
tools\diff\port\pklc_test.exe tests\compiler\x64_test.pkl
exit 0 = pass
```

The seed's middle argument is the same historical placeholder; the test driver
does not need a runtime archive.

## Run a test suite

The single-file `pklc` release wraps the same harness as `pklc test [file|dir]`.
With no argument it discovers `tests/**/*_test.pkl` (or the caller directory),
runs each suite against the runtime sources it carries, caches harnesses under
`.pickle/test`, and exits nonzero if any suite fails.


