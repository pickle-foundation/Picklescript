# PickleScript

PickleScript is a self-hosted programming language and toolchain. This repository contains the compiler, CLI, runtime, and standard library, all written in PickleScript.

The legacy Rust bootstrap compiler is maintained separately: [PickleScript-Legacy-Compiler](https://github.com/pickle-foundation/Picklescript-Legacy-Compiler).

## Build

The compiler can rebuild itself using the committed bootstrap executable at `tools\diff\selfhost\seed.exe`. You don't need Rust, Cargo, or an internet connection.

To build the Windows x86-64 CLI, run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1
```

The script writes `dist\pklc.exe`. You can change the output directory with `-OutDir <path>`.

The first build takes a few minutes because the seed compiles the compiler and runtime from source. The resulting executable is a development build and loads `runtime\` and `stdlib\` from the repository, so keep the checkout around.

The release build produces a standalone executable.

### Build using the seed directly

You can also run the bootstrap compiler yourself:

```powershell
New-Item -ItemType Directory -Force dist | Out-Null
tools\diff\selfhost\seed.exe cli\pklc.pkl picklescript.toml dist\pklc.exe
dist\pklc.exe --version
```

The seed accepts a source file, a historical placeholder argument, and an output path. The middle argument is ignored. The compiler includes the full import closure in the output, so there's no runtime archive to supply. `picklescript.toml` is used here simply to fill the unused argument.

### Build the development drivers

To build the test and development drivers:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\selfhost.ps1 -Seed tools\diff\selfhost\seed.exe
```

The drivers are written to `tools\diff\port`.

## Targets

`pklc build` supports these targets:

| Target | Format | Architecture |
|---|---|---|
| `win` | PE/COFF | x86-64 |
| `linux` | ELF | x86-64 |
| `linux-arm64` | ELF | AArch64 |

The committed seed and `build.ps1` target Windows x86-64. Linux x86-64 has been tested on Ubuntu. Linux AArch64 has been tested under `qemu-aarch64`; it has not yet been verified on physical ARM64 hardware.

See [CHANGELOG.md](CHANGELOG.md) for the latest platform and test status.

## Repository layout

- `compiler/` - compiler source, including the lexer, resolver, type checker, x86-64 and AArch64 backends, and PE/COFF and ELF linkers.
- `runtime/` - garbage collector, shadow registry, platform backends, and runtime helpers.
- `cli/` - command-line tools for building, running, testing, and cross-compiling.
- `stdlib/` - standard library source.
- `tools/` - build scripts, test suites, qualification tools, and the committed bootstrap compiler at `tools/diff/selfhost/seed.exe`.

## Verify a fresh clone

The repository includes everything needed to build and test the toolchain. No Rust toolchain or network connection is required.

Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\battery_lite.ps1
```

This rebuilds the test drivers using the committed seed, then runs:

- The compiler tests in `tests/compiler/*_test.pkl` (29 modules).
- The runtime assertion tests in `tests/runtime/*_test.pkl` (52 modules).

A full run usually takes around 15–20 minutes on a desktop.

## Build a test driver manually

If you only need to build the compiler test driver:

```powershell
New-Item -ItemType Directory -Force tools\diff\port | Out-Null
tools\diff\selfhost\seed.exe cli\test.pkl picklescript.toml tools\diff\port\pklc_test.exe
tools\diff\port\pklc_test.exe tests\compiler\x64_test.pkl
```

The test driver uses the same historical placeholder argument as the main compiler. It does not need a runtime archive.

An exit code of `0` means the test passed.

## Run tests with pklc

The release version of `pklc` includes the test harness. Run a specific file or directory with:

```powershell
pklc test [file|dir]
```

With no path, `pklc test` searches for `tests/**/*_test.pkl` in the current project, or uses the caller's directory. It builds and runs each test against the runtime sources bundled with the executable, caches test harnesses under `.pickle/test`, and returns a nonzero exit code if a test fails.
