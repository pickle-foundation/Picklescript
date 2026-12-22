# Testing support

The harness behind `pklc test`, plus the public helpers it exposes.

Modules on this page:

- [`std.test`](#std-test)

<a id="std-test"></a>
## `std.test`

The test harness used by `pklc test`. Most programs use `test fn`, `test(...)`, `describe(...)`, and `expect(...)` directly; this module holds the runner.

```pkl
import * from std.test
```

### Constants

| Name | Type |
| --- | --- |
| `HOOK_BEFORE_ALL` | `int` |
| `HOOK_BEFORE_EACH` | `int` |
| `HOOK_AFTER_EACH` | `int` |
| `HOOK_AFTER_ALL` | `int` |

### `class TestCase`

| Member |
| --- |
| `constructor(name: string, body: fn () -> string?)` |
| `var name: string` |
| `var body: fn () -> string?` |

### `class Hook`

| Member |
| --- |
| `constructor(group: string, kind: int, body: fn ())` |
| `var group: string` |
| `var kind: int` |
| `var body: fn ()` |

### `class NameParts`

| Member |
| --- |
| `constructor(group: string, desc: string)` |
| `var group: string` |
| `var desc: string` |

### Functions

| Function | Description |
| --- | --- |
| `fn splitTestName(name: string) -> NameParts` | Split a compiled test name `"g1 > g2 > desc"` into its (group path, test description). A name with no `" > "` lives in the root group. |
| `fn groupPrefixes(group: string) -> List<string>` | Every proper ancestor group string of `group` (the prefixes of its path). `""` (root) yields `[]`; `"a > b"` yields `["a", "a > b"]`. |
| `fn runTests(tests: List<TestCase>, hooks: List<Hook>) -> int` | Run every registered test (group-aware: emits `describe` headers, runs the group's `beforeAll`/`beforeEach`/`afterEach`/`afterAll` hooks around each test, and reports one line per test plus a summary). Returns 0 when all tests pass, 1 when any test recorded a failure. |

Additional signatures:

| Function |
| --- |
| `fn noopStr() -> string?` |
| `fn noop()` |
| `fn splitStr(s: string, sep: string) -> List<string>` |
| `fn lastSeg(group: string) -> string` |
| `fn isNone(detail: string?) -> bool` |
| `fn indent(depth: int) -> string` |
| `fn runHooks(hooks: List<Hook>, group: string, kind: int)` |
| `fn groupHeader(group: string, depth: int)` |
| `fn report(desc: string, depth: int, ok: bool, detail: string?)` |
| `fn reportSummary(passed: int, failed: int)` |

