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

## Native libraries

`pklc build` can emit a library instead of an executable:

| Flag | Required target | Default output |
|---|---|---|
| `--dll` | `win` | `<base>.dll` |
| `--so` | `linux`, `linux-arm64` | `<base>.so` |

Mark a top-level function with `#[export]` or `#[export("c_name")]` to expose
it. Export names must be C identifiers, and `pickle_init` is reserved.

```pickle
module bridge

#[export("pickle_add")]
fn add(a: int, b: int) -> int {
    a + b
}
```

```powershell
pklc build --dll bridge.pkl -o bridge.dll
pklc build --so --target linux bridge.pkl
pklc build --so --target linux-arm64 bridge.pkl
```

Each build writes `<artifact>.pki` and `<artifact>.h` next to the library. The
`.pki` file is the language-neutral interface: it carries the ABI version,
artifact kind, target, the init contract, and one signature record per export.
The `.h` file is a convenience for C and C++ hosts. You do not need a C
toolchain to build or use a PickleScript library, and hosts in other languages
can ignore the header.

Call `pickle_init` once before the first export. It is idempotent and returns 0
on success. A throw that escapes setup or an exported body is fatal to the host
process: the library writes `uncaught exception: <message>` to stderr and exits
1.

The 0.3.0 boundary is scalar-only. These are the types a host sees at the
boundary; the C spellings are listed because that is how DLL and shared-object
ABIs describe them:

| PickleScript | Boundary type |
|---|---|
| `int` | `int64_t` |
| `float` | `double` |
| `bool` | `uint8_t` |
| `byte` | `uint8_t` |
| `char` | `uint32_t` |
| `void` return | `void` |

A `byte` parameter is masked on entry, so a caller may leave the upper bits of
the argument register unspecified. `Str`, `Ptr`, and `Unit` parameters are
rejected before any interface text is written.

The `.pki` file is a line-oriented manifest for tools that do not want to parse
C. Its first line is `pki 1`, and the `abi` line carries the ABI version. The
format has its own schema version so it can grow without silently changing the
meaning of an older file.

0.3.0 libraries link the Pickle runtime into the DLL or shared object, so
they do not need a separate runtime library. A shared-runtime mode is planned
for 0.3.1.

### Calling C functions

`#[extern("library")]` declares a function the linker resolves from a system
library. The optional second string overrides the C symbol name, and the
optional third string names a narrow return ABI:

```pickle
#[extern("kernel32.dll")]
fn getTicks() -> int

#[extern("libm.so.6", "sqrt")]
fn cSqrt(x: float) -> float

#[export]
fn elapsed_ms() -> int {
    getTicks()
}
```

An `#[extern]` declaration has no body. Parameters and the return value use the
same scalar boundary as exports, plus raw pointers. `int` is 64-bit, so a C
function that returns a narrower integer must name that width in the third
argument: `u8`, `i8`, `u16`, `i16`, `u32`, `i32`, `u64`, `i64`, `usize`,
`isize`, `ptr`, `f64`, `bool`, or `void`. The generated trampoline narrows or
sign-extends the result to the declared Pickle type.

On Windows the library is the DLL name (`kernel32.dll`, `ucrtbase.dll`). On
Linux it is the SONAME the loader knows (`libc.so.6`, `libm.so.6`). Windows
imports use the PE import table; ELF imports get a PLT stub, a GOT slot, a
`JUMP_SLOT` relocation and a `DT_NEEDED` entry. An artifact with no imports
keeps the freestanding layout. The host loader resolves imports when the
program starts or the shared object is opened, so building still never invokes
a C toolchain.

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

A full run usually takes around 15-20 minutes on a desktop.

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
