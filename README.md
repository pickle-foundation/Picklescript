# Picklescript

Picklescript is a self-hosted programming language and toolchain. This repository contains the Picklescript compiler, CLI, and runtime implementation (Picklescript-only).

For the legacy Rust bootstrap compiler, see [Picklescript-Legacy-Compiler](https://github.com/pickle-foundation/Picklescript-Legacy-Compiler).

## Build

The compiler is self-hosted. The committed seed at
`tools\diff\selfhost\seed.exe` is the bootstrap compiler, so no Rust
toolchain, cargo, or network access is required.

Build the CLI with the helper script:

```
powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1
```

This writes `dist\pklc.exe`. Use `-OutDir <path>` to choose another output
directory. The first build takes a few minutes because the seed compiles the
compiler and runtime from source.

Or invoke the seed directly:

```
New-Item -ItemType Directory -Force dist | Out-Null
tools\diff\selfhost\seed.exe cli\pklc.pkl tools\diff\rtlib.ar dist\pklc.exe
dist\pklc.exe --version
```

The arguments are the source file, the runtime archive, and the output path.
To build the full set of test and development drivers:

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\selfhost.ps1 -Seed tools\diff\selfhost\seed.exe
```

This writes the drivers to `tools\diff\port`.

## Layout

- `compiler/` - the self-hosted Picklescript compiler (plexer, resolver, checker, x64 back end, PE linker).
- `runtime/` - the runtime archive sources: GC engine, shadow registry, box/math/mapping helpers.
- `cli/` - the command-line drivers (build, run, test, rtlib archiver).
- `stdlib/` - the standard library.
- `tools/` - the qualification batteries and the self-host genesis seed (`tools/diff/selfhost/seed.exe`, committed).

## Verify a fresh clone

Everything needed to build and test the toolchain ships in this repository - no Rust
toolchain and no network access:

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\battery_lite.ps1
```

This rebuilds the test drivers from the committed seed, refreshes the runtime
archive if its inputs changed, then runs the compiler corpus (`tests/compiler/*_test.pkl`,
29 modules) and the full runtime assert suite (`tests/runtime/*_test.pkl`,
52 modules).
Warm wall time is roughly 15-20 minutes on a plain desktop.

## Build a test driver by hand

```
New-Item -ItemType Directory -Force tools\diff\port | Out-Null
tools\diff\selfhost\seed.exe cli\test.pkl tools\diff\rtlib.ar tools\diff\port\pklc_test.exe
tools\diff\port\pklc_test.exe tests\compiler\x64_test.pkl tools\diff\rtlib.ar
exit 0 = pass
```

## Run a test suite

The single-file `pklc` release wraps the same harness as `pklc test [file|dir]`.
With no argument it discovers `tests/**/*_test.pkl` (or the caller directory),
runs each suite against the embedded runtime archive, caches harnesses under
`.pickle/test`, and exits nonzero if any suite fails.


