# Environment variables

PickleScript reads a small set of environment variables. They fall into three groups: runtime behavior of a compiled program, compiler diagnostics, and package publishing.

Set them in the shell that launches `pklc` or the compiled program. A compiled executable does not need `pklc` present, but it still reads the runtime variables below at startup.

```powershell
$env:PKL_NO_AUTO_GC = "1"
.\dist\pklc.exe run app.pkl
```

```sh
PKL_NO_AUTO_GC=1 ./pklc run app.pkl
```

## Switch semantics

Most compiler switches are three-state. The variable is unset, explicitly `0`, or any other value:

| Value | Effect |
| --- | --- |
| unset | The feature is enabled. |
| `0` | The feature is disabled. |
| anything else, including `1` and an empty value | The feature is enabled. |

The runtime variables `PKL_NO_AUTO_GC` and `PKL_STRESS_GC` are presence switches: any value turns them on. `PKL_GC_THRESHOLD` takes a decimal byte count.

## Runtime

| Variable | Values | Effect |
| --- | --- | --- |
| `PKL_NO_AUTO_GC` | any value | Disables automatic collection. The heap grows until an explicit `gcCollect(true)` or the process exits. A long build under this setting can exhaust memory. |
| `PKL_GC_THRESHOLD` | positive decimal bytes | Fixes the collection threshold and disables the adaptive policy. `0`, a negative value, or no digits leaves the default policy in place. Read on the first managed allocation. |
| `PKL_STRESS_GC` | any value | Collects on every allocation trigger instead of waiting for a threshold. Useful for shaking out missing roots; very slow. |
| `PKL_GIL` | `1` or any nonzero value | Keeps the process-wide lock in force, serializing threads. `0` explicitly selects the default parallel mode. Read once by `pickle_runtime_init`. |

`PKL_NO_AUTO_GC` is meant for benchmarks and leak hunts. Do not set it when building the compiler itself: the compiler's live set is large enough that a build can fail on raw allocation instead of finishing.

The program can also set the threshold at runtime with `gcSetThreshold(bytes)`, which takes precedence the same way the environment variable does. See [Unsafe code](../language/unsafe.md) for the collector diagnostics builtins.

## Compiler

These switches exist to bisect a suspected compiler bug. They are not a stable interface, and a build with one of them turned off can produce slower or differently shaped code. Unset them for normal work.

| Variable | Disables when `0` | Default |
| --- | --- | --- |
| `PKL_GVN` | Global value numbering. | enabled |
| `PKL_RANGE` | Range analysis. | enabled |
| `PKL_VERIFY_MIR` | MIR verification. `0` skips the verifier; any other value verifies. | enabled |
| `PKL_INTRINSIC_<NAME>` | The named intrinsic expansion. | enabled |

`PKL_STDLIB_SOURCE=1` is different from the bisection switches: it makes a release compiler ignore its embedded stdlib image and resolve `runtime.*` and `std.*` from source files. Use it from a source checkout when working on the runtime or standard library. Without a source checkout, a build that needs an embedded module fails with the missing module diagnostic instead of extracting anything.

`PKL_X64_PIN_LIMIT` takes a nonnegative decimal count and caps how many hot
slots the x86-64 backend keeps in callee-saved registers. The default is 3.
`0` disables slot pins, and a value at or above the number of callee-saved
registers restores the uncapped placement. Every pinned register is taken away
from the register allocator, so a large cap can spill temporaries; it is a
tuning knob rather than a bisection switch.

### Intrinsic switches

`PKL_INTRINSIC_<NAME>=0` leaves the corresponding call in place instead of expanding it. The names are:

| Name | Expansion |
| --- | --- |
| `LIST_GET` | List reads with a known element representation |
| `LIST_SET` | List writes with a known element representation |
| `LIST_PUSH` | List pushes with a known element representation |
| `MANAGED_ALLOC` | Managed allocations that can use the free lists directly |
| `UNBOX` | Scalar unboxing |
| `BOX` | Scalar boxing |
| `STR_CONCAT` | Two-string concatenation |
| `RAW_FAST` | Scalar list fast paths proven from a raw-list constructor |

The list-push family also has per-variant switches. `PKL_INTRINSIC_LIST_PUSH=0` disables all of them; an explicit `0` on `PKL_INTRINSIC_PUSH_MANAGED`, `PKL_INTRINSIC_PUSH_INT`, `PKL_INTRINSIC_PUSH_BOOL`, or `PKL_INTRINSIC_PUSH_CHAR` disables only that element kind while the family stays on.

Disabling an intrinsic changes generated code but not program output. Compare two builds when bisecting.

## Package publishing

| Variable | Effect |
| --- | --- |
| `PICKLE_TOKEN` | Registry token used by `pklc publish`. When unset, the CLI reads `.pickle/token` in the project. |

## Files and caches

The CLI locates its test harness cache and package cache through the usual platform variables: `XDG_CACHE_HOME`, then `HOME`, then `TMPDIR` on POSIX, and the Windows profile and temp directories on Windows. Setting `TMPDIR` to a fast local disk can speed up repeated `pklc test` runs. A release compiler reads its embedded stdlib image from the executable and does not extract runtime or standard library files to a cache directory.

## See also

- [Command line](../getting-started/cli.md) for the commands that read these settings.
- [Ownership and manual allocation](../language/ownership.md) for explicit allocation lifetimes.
- [Limitations](../language/limitations.md) for the current platform gaps.
