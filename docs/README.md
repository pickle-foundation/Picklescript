# PickleScript documentation

PickleScript is a small, statically typed programming language with classes, structs, enums, interfaces, generics, exceptions, tasks, and a batteries-included standard library. The compiler is self-hosted: it is written in PickleScript and builds itself from a committed seed. It builds self-contained executables and native DLL or shared-object libraries.

This documentation describes version `0.4.3` and the behavior of the current compiler. Where a feature is incomplete, the page says so instead of describing an intended design.

## Start here

| Page | What it covers |
| --- | --- |
| [Installation](getting-started/installation.md) | Build or obtain `pklc`, supported targets, and the first build |
| [Your first program](getting-started/first-program.md) | Run, check, and build a program |
| [Projects](getting-started/projects.md) | `pklc new`, source layout, modules, and tests |
| [Command line](getting-started/cli.md) | Every `pklc` command and option |
| [Language overview](language/README.md) | Language reference and topic index |
| [Native libraries and C interop](language/interop.md) | Export functions to DLL and shared-object hosts, and call C functions |
| [Ownership and manual allocation](language/ownership.md) | `#[manualAlloc]`, moves, `free()`, and owned fields |
| [Deprecations](language/deprecations.md) | `#[deprecated]`, warnings, and `--deny-deprecated` |
| [Environment variables](reference/environment.md) | Runtime collection controls, compiler bisect switches, and `PICKLE_TOKEN` |
| [Standard library](stdlib/README.md) | Module reference with signatures |
| [Packages](packages/README.md) | Manifests, dependencies, and the registry |
| [Examples](examples/README.md) | Complete runnable programs |
| [Builtins](reference/builtins.md) | Functions and methods that are always in scope |
| [Limitations](language/limitations.md) | Known gaps in the current implementation |

## A first look

```pkl
fn main() {
    let names = ["Ada", "Grace", "Linus"]
    for (name in names) {
        println("hello, " + name)
    }
}
```

Save this as `hello.pkl` and run it:

```text
pklc run hello.pkl
```

## Status

| Target | Status |
| --- | --- |
| Windows x86-64 | Reference target. Compiler, runtime, standard library, test harness, package commands, and DLL output are verified here. |
| Linux x86-64 | Same command set as Windows, including `run`, `test`, the package commands, networking, DNS, TLS, and shared-object output. |
| Linux AArch64 | Same command set as x86-64, including shared-object output; local checks use `qemu-aarch64`, and the compiler and runtime lane run natively on GitHub Actions ARM64 runners. There is no native ARM64 timing baseline. |
| Linux riscv64 | Cross-compilation target for executables and shared objects, exercised under `qemu-riscv64`. There is no verified hardware path. |

The examples in this documentation are verified with the Windows x64 build. The Linux builds accept the same source and command set; platform-specific behavior is called out on the relevant pages.

Version `0.3.0` added native library output. `pklc build --dll` writes a Windows DLL, and `pklc build --so` writes a Linux shared object for x86-64, AArch64, or riscv64. Each library is self-contained by default, and the build writes a `.pki` interface manifest, a C header, a `.pc` file, and a CMake package config beside it. A DLL build also writes a `.def` export list for the host's import-library step.

Version `0.3.1` adds the optional shared runtime, signed release manifests, JSON diagnostics, `pklc doctor` and `pklc clean`, and one release driver for every host. `pklc build --dll --shared-runtime` or `pklc build --so --shared-runtime` writes `pickle_runtime.dll` or `libpickle_runtime.so` beside the library and links the library against it, so the runtime is deployed once instead of inside every library. See [Native libraries and C interop](language/interop.md), [Command line](getting-started/cli.md), and [Release verification](getting-started/installation.md#verify-a-release).

Version `0.3.2` closes the defects that were listed in [Limitations](language/limitations.md): float literals accept digit separators, an explicit `-> ()` is a working unit function, `none` is accepted for a raw pointer default or initializer, and the checker proves a local is assigned before it is read. A type name in a `match` arm, a rest parameter, and a struct `constructor` or `init` block are now rejected with the real cause, and `x == none` and `some(x)` name the supported forms. It adds no language feature.

Version `0.4.0` makes release compilers source-free: the runtime and standard library travel as a verified internal image rather than extracted source. `pklc doctor` and `pklc jar` report the image hash, format version, and stdlib ABI. Corrupt or incompatible images fail closed, and diagnostics for image modules show the module path, line, and column without a source snippet or caret. Set `PKL_STDLIB_SOURCE=1` to keep a source-based build for standard library work. Lockfiles record `stdlib_abi` and reject packages recorded for another compiler ABI.

Version `0.4.1` hardens `std.crypto`: streaming SHA-1, SHA-256, SHA-384, and SHA-512 plus streaming HMAC classes, HKDF-SHA256/512, `secureZero` for raw buffers, bounded `randomBytes`, and documented constant-time behavior. Persisted lowering cache keys and test harness tags use a versioned truncated SHA-256 with atomic cache writes, and `pklc clean --cache` removes only the cache directories.

Version `0.4.2` adds pure-Pickle Ed25519 verification, signed registry metadata with pinned keys and rotation overlap, signed package manifests, lockfile version 2 signature references, and offline `pklc verify` for manifests, archives, and installed packages. Release provenance records compiler version, build flags, and sidecar hashes, and reproducible archive packing is checked on every evidence run.

Version `0.4.3` adds range membership with `in`, match range patterns, `try` expressions, rest parameters, and named and default arguments on builtin and function-value calls. `#[deprecated]` reports warnings with an optional `since:` note and `--deny-deprecated` promotes them to errors. Closure mutation remains a documented limitation: captured locals stay by value.

The `0.5.0` development line makes `==` and `!=` structural for lists, maps, tuples, options, enums and structs while classes and interfaces stay identity-based. Options compare with `none` directly, and map keys use the same equality and hashing contract, including identity-based class keys and IEEE float key rules.

## Conventions

- Code blocks marked `pkl` are PickleScript.
- Code blocks marked `text` show terminal output.
- A path such as `src/main.pkl` is relative to the project root unless stated otherwise.
- Signatures use the same spelling as the standard library source, including default arguments.
- The documentation uses `none` for the absent case of an optional value. `Option<T>` is written `T?` in source code.

## Getting help

```text
pklc help
pklc --version
pklc doctor
```

The compiler also accepts `pklc lex`, `pklc ir`, `pklc irx`, `pklc mir`, `pklc lir`, `pklc explain`, `pklc history`, and `pklc builds` for diagnostics. Those commands are aimed at compiler development and are not needed to use the language.
