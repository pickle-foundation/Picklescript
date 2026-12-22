# PickleScript

**A statically typed, self-hosted programming language.**

PickleScript is a compiled programming language and native toolchain. Its compiler, runtime, CLI and standard library are written in PickleScript itself.

It features native code generation, type inference, automatic memory management, concurrency, C interoperability and a growing package ecosystem.

## Explore

- [Website](https://picklescript.xyz/)
- [Documentation](https://github.com/pickle-foundation/Picklescript/tree/main/docs)
- [Learn PickleScript](https://picklescript.xyz/learn)
- [Examples](https://picklescript.xyz/examples)
- [Package Registry](https://picklescript.xyz/packages)
- [Releases](https://github.com/pickle-foundation/Picklescript/releases)
- [Changelog](CHANGELOG.md)

## Quick start

Download the latest compiler from [Releases](https://github.com/pickle-foundation/Picklescript/releases).

Create `hello.pkl`:

```pickle
fn main() {
    let name = "world"
    print("Hello, {name}!")
}
```

Run it:

```powershell
pklc run hello.pkl
```

Build a native executable:

```powershell
pklc build hello.pkl --target win --release
```

## Features

- **Self-hosting compiler:** The compiler rebuilds itself from PickleScript source.
- **Static typing:** Compile-time type checking with type inference.
- **Native compilation:** Windows PE/COFF and Linux ELF targets.
- **Multiple architectures:** x86-64, AArch64 and RISC-V 64.
- **Memory management:** Integrated garbage collector.
- **Concurrency:** Async operations, threads and synchronization.
- **Native interoperability:** Import C functions and export native libraries.
- **Package management:** Install and manage community packages.
- **Built-in testing:** Run compiler and runtime tests through `pklc`.

## Supported targets

| Target | Format | Architecture |
|---|---|---|
| `win` | PE/COFF | x86-64 |
| `linux` | ELF | x86-64 |
| `linux-arm64` | ELF | AArch64 |
| `linux-riscv64` | ELF | RISC-V 64 (RV64GC) |

Linux ARM64 runs natively on GitHub Actions ARM64 runners (compiler and runtime lane); local checks use QEMU. RISC-V 64 is tested under QEMU. Neither has a native timing baseline.

See [CHANGELOG.md](CHANGELOG.md) for current platform and test status.

## Native libraries

PickleScript can also produce native libraries:

| Option | Output |
|---|---|
| `--dll` | Windows DLL |
| `--so` | Linux shared object |

Use `#[export]` to expose functions through the native ABI and `#[extern]` to import functions from system libraries.

Generated libraries include `.pki` interface manifests and C-compatible `.h` headers. The C ABI is version 2: the version 1 scalar mapping is unchanged, `string` parameters cross as borrowed NUL-terminated `const char*`, `string` results are library-owned `char*` buffers released with `pickle_free`, and raw pointers cross as `void*`.

See the [documentation](https://github.com/pickle-foundation/Picklescript/tree/main/docs) for details.

## Building from source

The repository includes a committed Windows x86-64 bootstrap compiler at `tools/selfhost/seed.exe`.

No Rust, Cargo or internet connection is required.

Build the compiler:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1
```

The resulting development compiler is written to `dist/pklc.exe` and uses the repository's runtime and standard library sources.

Release builds produce standalone executables.

## Testing

Run the repository's lightweight test battery:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/battery/battery_lite.ps1
```

This rebuilds the test drivers and runs the compiler and runtime assertion suites.

You can also run tests using the release compiler:

```powershell
pklc test [file|dir]
```

## Repository structure

| Directory | Contents |
|---|---|
| `compiler/` | Compiler and native backends |
| `runtime/` | Garbage collector and runtime |
| `cli/` | Command-line tools |
| `stdlib/` | Standard library |
| `tests/` | Compiler and runtime tests |
| `tools/` | Build scripts and development tools |
| `docs/` | Documentation source |

## Legacy compiler

The original Rust bootstrap compiler is maintained separately:

[PickleScript-Legacy-Compiler](https://github.com/pickle-foundation/Picklescript-Legacy-Compiler)

The current compiler and toolchain are written in PickleScript.

## Contributing

Contributions, bug reports and feedback are welcome.

[Open an issue](https://github.com/pickle-foundation/Picklescript/issues) or explore the [source code](https://github.com/pickle-foundation/Picklescript).

**Built with PickleScript.**
