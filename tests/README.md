# Tests

`pklc test` compiles a test file into a native harness, runs it, and reports
one line per `test fn`. The harness is a normal PickleScript program, so the
same suites run on every supported host.

```text
tests/
    pickle/        language suites: syntax, types, classes, concurrency
    compiler/      compiler suites: frontend, IR, backends, linkers, CLI
    runtime/       GC, object model, filesystem, threads, math
    stdlib/        std.* suites
    elf/           small programs used to inspect ELF codegen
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

The harness cache lives under `.pickle/test` and is named after the test file's
basename, so do not run two files with the same basename at the same time.
`pklc clean` removes the cache.

Tests use `expect(value).toBe(expected)`, `expect(value).toExist()` and
`assert(condition, "message")` from the bundled prelude.

Platform-specific runtime fixtures end in `_win.pkl` and are run by
`tools\battery_lite.ps1` on Windows only. The portable `tests/runtime` glob
keeps host-neutral files so the Linux lanes can run it unchanged.
