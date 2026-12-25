# Tests

`pklc test` compiles a test file into a native harness, runs it, and reports
one line per `test fn`. The harness is a normal PickleScript program, so the
same suites run on every supported host.

```text
tests/
    pickle/        language suites: syntax, types, classes, concurrency
    compiler/      compiler suites: frontend, IR, backends, linkers, native
                   libraries, CLI
    runtime/       GC, object model, filesystem, threads, math, ABI
    stdlib/        std.* suites
    async/         async and scheduler programs
    integration/   multi-file programs that build and run end to end
    symoverride/   symbol override fixtures
    elf/           small programs used to inspect ELF output
    tmp/           ignored scratch space, not part of the suite
```

Run a directory, a single file, or everything below the current project:

```text
pklc test tests/pickle
pklc test tests/pickle/arithmetic_test.pkl
pklc test
```

A directory runs its `*_test.pkl` files. A file named on the command line runs
even when its name does not match.

The harness cache lives under `.pickle/test`. Each entry is named after the
test file's basename plus a versioned truncated SHA-256 tag of its full path,
so files with the same basename in different directories do not collide.
`pklc clean --cache` or `pklc clean` removes the cache.

Tests use `expect(value).toBe(expected)`, `expect(value).toExist()` and
`assert(condition, "message")` from the bundled prelude.

`tests/pickle/process_test.pkl` drives `cmd.exe` and `findstr`, and `run_spawn`
is not ported on Linux, so that file is Windows-only. Skip it when running the
pickle lane on another host.

## Platform fixtures

The portable globs pick up `*_test.pkl`. A runtime fixture that can only run
on Windows ends in `_win.pkl` (for example `abi_fs_win.pkl` and
`abi_parallel_win.pkl`). A Windows-targeting `pklc test` collects those
fixtures with the portable files, and a POSIX binary reports them as skipped.
Keep host-neutral tests in the plain names so the Linux lanes run the same
files unchanged.

## Test lanes

```text
pklc test tests/compiler      compiler suites
pklc test tests/runtime       runtime suite
pklc test tests/pickle        language suite
tools\battery\battery_lite.ps1                 behavior lane (compiler and
                                               runtime, sharded)
tools\battery\battery_lite.ps1 -SkipRuntime    compiler-only slice
tools\battery\battery_full.ps1                 full qualification battery
```

The battery scripts fail on a failing file or a failing `test fn`. They run
with automatic collection enabled and add the `*_win.pkl` fixtures on Windows.

Non-native targets are tested by building the program and running it under
`qemu-aarch64` or `qemu-riscv64`. QEMU proves output parity only; it is not a
performance measurement.
