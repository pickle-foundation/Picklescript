# Testing

`pklc test` compiles a test harness and runs the `test` declarations in each file. The harness is native to the host: PE/COFF on Windows x64 and ELF on Linux x86-64 or Linux AArch64.

## Test declarations

Two forms are supported:

```pkl
fn add(a: int, b: int) -> int {
    a + b
}

test fn addition_works() {
    expect(add(2, 3)).toBe(5)
}

test("strings contain", {
    expect("pickle").toContain("ick")
})

describe("math", {
    test("adds negatives", {
        expect(add(-1, -2)).toBe(-3)
    })
})
```

`test fn name()` declares a named test. `test("name", { ... })` and `describe("name", { ... })` take a block. `describe` groups tests and indents their output.

Tests are discovered in source order. There are no setup, teardown, or fixture hooks.

## Assertions

`expect(value)` starts a matcher chain. `assert(condition, message)` is a separate builtin that aborts the process on failure; use it for invariants, not for test assertions.

| Matcher | Argument | Behavior |
| --- | --- | --- |
| `toBe(expected)` | Any | Equality |
| `toEqual(expected)` | Any | Equality |
| `toBeTruthy()` | None | Value is true |
| `toBeFalsy()` | None | Value is false |
| `toBeNull()` | None | Value is null or absent |
| `toExist()` | None | Value is present |
| `toHaveLength(n)` | `int` | String, list, or map length |
| `toContain(value)` | Element type | String substring, list element, or map key |
| `toBeGreaterThan(n)` | Numeric | Numeric comparison |
| `toBeLessThan(n)` | Numeric | Numeric comparison |

Append `.not()` before a matcher to invert it:

```pkl
expect(add(1, 1)).not().toBe(3)
```

`toBe` and `toEqual` allow an `int` versus `float` comparison. Other matchers require the exact type.

## Running tests

With no argument, `pklc test` searches `tests/**/*_test.pkl` under the nearest project root, or under the current directory when there is no manifest. A directory argument runs every `*_test.pkl` below it. A file argument runs that file. Files ending in `_win.pkl` hold Windows-only fixtures: a Windows compiler runs them, and a Linux compiler reports them as skipped.

```text
pklc test
pklc test tests\app_test.pkl
pklc test tests
```

Output for a passing file:

```text
running 3 test(s) from tests\app_test.pkl
test addition_works ... ok
test strings contain ... ok
describe math
  test adds negatives ... ok
test result: 3 passed; 0 failed

pklc test: 1 file(s) passed; 0 failed
```

A failing expectation prints the expected and received values and marks the test failed. The process exits 1 if any test fails. A file that fails to compile prints the same `file:line:col` block and caret as `pklc check`; a diagnostic inside the synthesized wrapper names the file as `<test> (harness)`.

## Platform note

The test harness is native to the host: PE/COFF on Windows x64 and ELF on Linux x86-64 or Linux AArch64. Tests run wherever the compiler runs; `pklc test` marks POSIX harnesses executable automatically.

The default `*_test.pkl` glob is portable. A fixture that needs Windows uses the `*_win.pkl` suffix. A Windows-targeting `pklc test` collects those fixtures together with the portable files; a POSIX binary reports them as skipped, so `pklc test tests/runtime` does not try to compile Win32-only helpers on Linux.

## Next

[Unsafe code](unsafe.md) covers raw memory and pointers.
