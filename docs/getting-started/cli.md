# Command line

`pklc` is the compiler and project driver. The Windows x64, Linux x86-64, and Linux AArch64 builds provide every command below. The Linux riscv64 build provides the same commands and is checked under `qemu-riscv64`. Every build can also cross-compile `linux-riscv64` executables and shared objects, which are validated under `qemu-riscv64`.

## Synopsis

```text
pklc <command> [arguments]
pklc <file.pkl> [arguments]
```

A bare `.pkl` path is treated as `pklc run <file.pkl>`.

## Program commands

### `pklc run`

```text
pklc run <file.pkl> [args...]
```

Compile and run a program in one step. Arguments after the file are passed to the program and are available through `args()`.

```text
pklc run greet.pkl Ada
```

`run` works the same on Windows x64, Linux x86-64, and Linux AArch64.

### `pklc build`

```text
pklc build <file.pkl> [--target <target>] [--dll | --so] [-o <output>]
```

Compile a standalone executable or a native library. The default output for an executable is the source name without `.pkl`, plus `.exe` on Windows. A library defaults to `<base>.dll` or `<base>.so`.

| Option | Meaning |
| --- | --- |
| `-o <path>`, `--out <path>` | Output path. The parent directory must exist. |
| `--target win` | Windows x86-64 PE/COFF. Accepts `windows`. |
| `--target linux` | Linux x86-64 ELF. Accepts `linux-x64`, `linux-amd64`, `posix`. |
| `--target linux-arm64` | Linux AArch64 ELF. Accepts `arm64`, `aarch64`, `linux-aarch64`. |
| `--target linux-riscv64` | Linux riscv64 ELF (RV64GC). Accepts `riscv64`. |
| `--dll` | Emit a Windows PE DLL. Requires `--target win`. |
| `--so` | Emit an ELF shared object. Requires `--target linux`, `--target linux-arm64`, or `--target linux-riscv64`. |
| `--shared-runtime` | Windows DLL or Linux shared object. Write `pickle_runtime.dll` or `libpickle_runtime.so` beside the library and import the runtime from it instead of embedding the runtime in the library. |
| `--runtime <dir>` | Use another runtime source directory. Advanced. |
| `--no-link` | Emit the object without linking an executable or library. Advanced. |
| `--json` | Print diagnostics as JSON Lines instead of the human blocks. Progress text such as `built <path>` is suppressed so stdout stays parseable. |
| `--deny-deprecated` | Promote `warning[W0400]` deprecation warnings to errors on every compile command (`check`, `build`, `run`, `test`, and the IR diagnostics). |
| `--keep-object` | Keep the intermediate object file. Advanced. |

The default target is the platform the compiler was built for: `win` on Windows, `linux` on Linux x86-64, `linux-arm64` on Linux AArch64, and `linux-riscv64` on Linux riscv64.

On success the command prints:

```text
built hello.exe
```

### `pklc build --dll` and `pklc build --so`

A library build exposes functions marked `#[export]` and writes four files beside the library: `<artifact>.pki`, `<artifact>.h`, `<artifact>.pc`, and `<artifact-stem>-config.cmake`. The `.pki` file is the language-neutral interface. The header is a convenience for C and C++ hosts, the `.pc` file drives `pkg-config`, and the CMake config defines an imported target named after the artifact stem. A DLL build also writes `<artifact>.def` with `pickle_init` and every exported name, which a Windows host turns into an import library with `dlltool` or `lib /def`. A library needs at least one exported function.

```text
pklc build --dll bridge.pkl -o bridge.dll
pklc build --so --target linux bridge.pkl
pklc build --so --target linux-arm64 bridge.pkl
pklc build --so --target linux-riscv64 bridge.pkl
```

The PickleScript runtime is linked into the artifact by default, so a library is self-contained. Call `pickle_init` once before the first export. A string result is released with `pickle_free` when the library provides it. See [Native libraries and C interop](../language/interop.md) for the ABI, ownership rules, and host examples.

`--shared-runtime` moves the runtime into a companion artifact:

```text
pklc build --dll --shared-runtime bridge.pkl -o bridge.dll
pklc build --so --target linux --shared-runtime bridge.pkl
pklc build --so --target linux-arm64 --shared-runtime bridge.pkl
pklc build --so --target linux-riscv64 --shared-runtime bridge.pkl
```

On Windows this writes `pickle_runtime.dll`; on Linux it writes `libpickle_runtime.so`. The library then carries only its own code. Windows resolves the runtime DLL from the application directory, and the Linux library records `$ORIGIN` as its run path, so `dlopen` finds the runtime artifact in the same directory. Both images are produced by one compilation, so class ids, string ids, and every other compile-time constant agree. The runtime artifact has no `pickle_init` and is not a host library on its own; keep loading the library and calling its `pickle_init`. A shared-runtime build assumes one library per runtime artifact: class ids are assigned at compile time and are not negotiated between libraries built separately.

### `pklc check`

```text
pklc check [--json] <file.pkl>
```

Parse, resolve, and type-check a program without running it. On success:

```text
ok hello.pkl
```

On failure it prints diagnostics and exits 1. Warnings such as `warning[W0400]` deprecation notices are printed before the `ok` line; `--deny-deprecated` turns them into errors and exits 1. `check` is available on Windows and Linux. With `--json` the diagnostics are JSON Lines and the `ok` line is suppressed; see [JSON diagnostics](#json-diagnostics).

### `pklc test`

```text
pklc test [file|dir]
```

Run test suites. With no argument, `pklc test` looks for `tests/**/*_test.pkl` below the nearest project root, or below the current directory when there is no manifest. `*_win.pkl` fixtures are included when the compiler targets Windows; a Linux compiler reports them as skipped. With a directory, it runs every `*_test.pkl` below that directory, plus the Windows-only fixtures on Windows. With a file, it runs that file.

```text
running 3 test(s) from tests/app_test.pkl
test addition_works ... ok
test strings contain ... ok
describe math
  test adds negatives ... ok
test result: 3 passed; 0 failed

pklc test: 1 file(s) passed; 0 failed
```

`pklc test` builds a native test harness: PE/COFF on Windows x64 and ELF on Linux x86-64 or Linux AArch64. Tests run wherever the compiler runs. See [Testing](../language/testing.md) for the test syntax.

### `pklc new`

```text
pklc new <name>
```

Create `<name>/main.pkl` with a `module <name>` declaration and a `main` function, plus a `picklescript.toml` naming the package `your-vendor/<name>` at version `0.1.0`. The manifest also pins the default registry public key, so signed package installs work immediately. The directory must not already exist. The manifest is what the package commands look for, so `pklc list` and `pklc add` work in the new project right away.

## Package commands

Package commands operate on the nearest directory with a `picklescript.toml`.

| Command | Purpose |
| --- | --- |
| `pklc add <vendor/package>[@constraint] [--pre] [--force]` | Add a dependency, resolve it, install it, and update the lockfile |
| `pklc install [--force]` | Install the versions recorded in `picklescript.lock` |
| `pklc update [--pre] [--force]` | Resolve newer versions allowed by the manifest |
| `pklc remove <vendor/package>` | Remove a dependency |
| `pklc list` | List installed packages |
| `pklc info <vendor/package>` | Show registry metadata for one package |
| `pklc search [query]` | Search the registry |
| `pklc publish [--repo <url>]` | Submit the repository to the registry |
| `pklc verify <path>` | Verify a signed manifest, archive, or installed package offline |
| `pklc verify --installed <vendor/package>` | Verify an installed package against the lockfile and pinned keys |

`--pre` allows prerelease versions. `--force` reinstalls even when the package is already present.

`pklc verify` checks Ed25519 signatures and SHA-256 file hashes without network access. With a directory, archive, `SHA256SUMS.txt`, or `pickle-manifest.json`, it verifies the release or package manifest and every listed file, and rejects unlisted files. `--key <file>` supplies a PEM or raw 64-hex public key; otherwise the project's `[registry] public_keys` or the built-in release public key is used. `--installed <vendor/package>` verifies an installed package against `picklescript.lock` and the pinned keys. The command prints `verified: ...` and exits 0, or prints `FAIL verify: ...` and exits 1.

Package commands work on Windows x64, Linux x86-64, and Linux AArch64. Archive extraction runs in-process, so no external `tar` is needed, and registry traffic uses TLS on every supported platform.

See [Packages](../packages/README.md) for the manifest and registry workflow.

## Information commands

| Command | Output |
| --- | --- |
| `pklc --version`, `pklc -V`, `pklc version` | `pickle 0.4.3` |
| `pklc help`, `pklc --help`, `pklc -h` | Usage summary |
| `pklc jar` | Live diagnostics with a pickle theme: version, image seal and hash, paths, test cache inventory and last failure |
| `pklc doctor` | Version, targets, image hash and format, stdlib ABI, sources, project and last failure |
| `pklc clean [--dry-run] [--cache]` | Remove build and test caches and default executables |

`pklc jar` reports the same live state as `pklc doctor` with a pickle theme. It prints the compiler version and host, the default target, whether the embedded stdlib image is sealed or the build is a source build, the image hash and format version, the stdlib ABI, the source and project locations, the number and total size of cached test harnesses, the pinned seed when there is one, and the last recorded error. It is safe to paste into a bug report, and it does not change any state.

`pklc doctor` prints stable key/value lines for a bug report: the binary target, the supported build targets, the embedded image hash and format version (or `none (source build)`), the stdlib ABI, whether sources come from the embedded image or the checkout the binary was built in, the project directory, the checkout's pinned seed when there is one, and the last build or check failure. A failure is recorded only inside a project with a `picklescript.toml`, so a failed check in a scratch directory leaves nothing behind. `pklc clean` removes `.pickle/test`, `target/pickle-cache/pkl`, the recorded failure and the `.exe` a plain build leaves beside each source; `--dry-run` lists them instead, and `--cache` removes only `.pickle/test` and `target/pickle-cache/pkl`, leaving recorded failures and built executables alone.

## Diagnostics

These commands are for compiler development. They accept source files and print intermediate forms.

| Command | Purpose |
| --- | --- |
| `pklc lex <file.pkl>` | Print tokens |
| `pklc ir <file.pkl>` | Print the intermediate representation |
| `pklc irx <file.pkl>` | Print the lowered intermediate representation |
| `pklc mir [--dump] <file.pkl>` | Print the optimized intermediate representation |
| `pklc lir [--dump] [--target win\|linux] <file.pkl>` | Print the x64 lower plan per function |
| `pklc explain <code>` | Explain a diagnostic code |
| `pklc history` | Show compiler history metadata |
| `pklc builds` | Show build metadata |
| `pklc image -o <path> [dir]` | Build the internal stdlib image from `runtime/` and `stdlib/` (release tooling) |

The exact output of these commands is not a stable public interface. `pklc image` writes an internal, compiler-version-locked image; it is not a public package or module format.

`pklc irx` keeps a disk cache under `target/pickle-cache/pkl`. Entries are keyed by a versioned truncated SHA-256 of the lowering fingerprint, written through a same-directory temporary file and atomic rename, and checked against the full fingerprint in the entry header on every read. `--no-cache` disables the cache for that run and `--cache-dir <dir>` moves it. Cache entries written by older versions use a different key scheme and are ignored as misses; `pklc clean --cache` removes them without touching build outputs or the recorded failure.

`pklc lir` prints the plan the x64 selector compiles: frame shape, call clobbers, register pins, shadow-root cells, and the allocator's placement of every virtual value. The text is deterministic, so two runs or two compiler revisions can be diffed line by line. `--target win` and `--target linux` select the ABI the matching build uses; the default is the build target of the platform the compiler runs on. The dump covers the x64 selector only, so `linux-arm64` and `linux-riscv64` are rejected.

## Error output

`check`, `build`, `run`, and the package commands print a diagnostic as its code and message, then the location and the source line with a caret under the span:

```text
error[E0308] -- type mismatch in initializer: expected `int`, found `string`
  --> src/main.pkl:4:5
   |
4 |     let n: int = "not an int"
   |     ^
    note: `string` does not satisfy `int`; use `as` for an explicit conversion
```

The path, line, and column name the file that produced the diagnostic, which may be an imported module rather than the file on the command line. The caret sits under the first byte of the span, and tabs in the printed source line expand to four columns so the caret stays aligned. Notes come after the source block. Modules loaded from the embedded stdlib image have line tables but no source text, so their diagnostics print only the module path, line, and column, with no source line or caret.

### JSON diagnostics

`pklc check --json` and `pklc build --json` write one JSON object per diagnostic, one per line (JSON Lines), instead of the human blocks. Each object names its schema, so a reader can reject an incompatible version:

```text
{"schema":"pickle.diagnostic/1","severity":"error","code":"E0308","path":"src/main.pkl","line":4,"column":5,"message":"type mismatch in initializer: expected `int`, found `string`","notes":[{"message":"`string` does not satisfy `int`","path":null,"line":null,"column":null}],"suggestions":[]}
```

`severity` is `error` or `warning`; warnings are included even though the human renderer prints errors only. `code`, `path`, `line`, and `column` are `null` when the diagnostic has no source site. `line` and `column` are 1-based. `notes` and `suggestions` are always arrays, and a note carries its own optional site. A failure outside source checking, such as a link error, is emitted with the same schema and a null site.

Progress text such as `built hello.exe` and `ok hello.pkl` is suppressed, so a successful run prints nothing and exits 0. The human renderer and its text are unchanged when `--json` is absent.

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | Success |
| 1 | Compile error, test failure, missing file, uncaught exception, or command error |
| other | Set by the program with `exit(n)`, or by a runtime abort |

A program can choose its own exit code with `exit(n)`. A runtime abort such as an out-of-bounds index can use a platform-specific status.

## Environment

A compiled program reads the runtime collector controls at startup. `pklc` reads a few diagnostic switches for the backend and the registry token for publishing.

| Variable | Effect |
| --- | --- |
| `PKL_NO_AUTO_GC` | Disables automatic collection. The heap grows until `gcCollect(true)` or exit. |
| `PKL_GC_THRESHOLD` | Fixes the collection threshold in decimal bytes and disables the adaptive policy. |
| `PKL_GIL` | `1` keeps the process-wide lock, serializing threads. |
| `PKL_STDLIB_SOURCE` | `1` ignores the embedded stdlib image and resolves `runtime/` and `stdlib/` from source files, for standard library work. |
| `PICKLE_TOKEN` | Registry API token used by `pklc publish`. |

The package manager also reads `.pickle/token` in the project root when `PICKLE_TOKEN` is not set.

The full list, including `PKL_STRESS_GC` and the compiler bisect switches, is in [Environment variables](../reference/environment.md).

## Next

[Language overview](../language/README.md)
