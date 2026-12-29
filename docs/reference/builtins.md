# Builtins

Builtins are functions and methods available without an import. This page lists the user-facing builtins and their current signatures. Parameter names in the signatures can be used as named arguments. Low-level platform primitives are excluded; they are not part of the public language surface.

## Output and conversion

| Signature | Behavior |
| --- | --- |
| `print(args...)` | Write each argument to standard output, concatenated with no separator |
| `println(args...)` | Same as `print`, then a newline |
| `str(x) -> string` | Convert an `int`, `float`, `bool`, `char`, `List<byte>`, or a union of stringable members |
| `format(template: string, args...) -> string` | Replace `%s` placeholders with arguments; `%%` is a literal percent |

`print` and `println` accept the types that can be rendered by the runtime, including scalars, strings, lists, maps, and class or struct values. Rendering of aggregates is diagnostic text such as `List(len=2)` or `Map(len=1)`, not a stable serialization. Use `str` when the exact text matters.

```pkl
fn main() {
    print("a", 1, true)
    println()
    println(format("%s + %s = %s", 2, 3, 5))
}
```

Output:

```text
a1true
2 + 3 = 5
```

`str` accepts `int`, `float`, `bool`, `char`, `List<byte>`, and a union whose members are all stringable. It does not accept a `string`, class, struct, enum, map, or a list of another element type. `format` accepts `string`, `int`, `float`, `bool`, `char`, and `byte` arguments.

`format` substitutes placeholders in order. Extra arguments are ignored. A placeholder with no corresponding argument is left as the literal `%s`.

## Math

| Signature | Behavior |
| --- | --- |
| `abs(x: int) -> int`, `abs(x: float) -> float` | Absolute value |
| `min(a, b)` | Smaller of two `int` or `float` values |
| `max(a, b)` | Larger of two `int` or `float` values |
| `clamp(x, lo, hi)` | `x` limited to the inclusive range |

If either argument to `min`, `max`, or `clamp` is `float`, the result is `float`.

```pkl
println(str(clamp(5, 1, 3)))
println(str(min(2.5, 1.5)))
```

Output:

```text
3
1.5
```

`min` and `max` take exactly two arguments. They do not scan a list; use `list.min()` and `list.max()` for that.

## Ranges

| Signature | Behavior |
| --- | --- |
| `range(end: int) -> List<int>` | `0` up to `end`, exclusive |
| `range(start: int, end: int) -> List<int>` | `start` up to `end`, exclusive |
| `range(start: int, end: int, step: int) -> List<int>` | Stepped sequence |

```pkl
for (n in range(0, 10, 3)) {
    println(str(n))
}
```

Output:

```text
0
3
6
9
```

A negative step counts down. A zero step is not useful and is not validated at compile time. `range` allocates a `List<int>`, so it can be indexed, measured with `len`, and stored. The range literal `0..4` is a separate `Range` value with a length but no list allocation.

## Files and directories

| Signature | Behavior |
| --- | --- |
| `read_file(path: string) -> string?` | Whole file contents, or `none` when unreadable |
| `write_file(path: string, text: string) -> bool` | Overwrite a file, or `false` on failure |
| `file_exists(path: string) -> bool` | Whether a file or directory exists |
| `delete(path: string) -> bool` | Remove a file or an empty directory |
| `mkdir(path: string) -> bool` | Create one directory level |
| `list_dir(path: string) -> List<string>?` | Child paths, or `none` when unreadable |
| `current_dir() -> string?` | Current working directory |

```pkl
fn main() {
    let dir = "tmpdata"
    println(str(mkdir(dir)))
    println(str(write_file(dir + "/a.txt", "hello")))
    println(read_file(dir + "/a.txt").unwrapOr("?"))
    println(str(delete(dir + "/a.txt")))
    println(str(delete(dir)))
}
```

Output:

```text
true
true
hello
true
true
```

Paths use the host syntax. `write_file` does not create parent directories. `mkdir` creates a single level; create parents first. `delete` does not recurse. `list_dir` returns full child paths in host order, not bare names.

Errors are values. A failed open, read, write, or delete returns `none` or `false`; these builtins do not throw.

## Streams

| Signature | Behavior |
| --- | --- |
| `stream_open_read(path: string) -> Stream?` | Open for reading |
| `stream_open_write(path: string) -> Stream?` | Open for writing, truncating |
| `stream_open_append(path: string) -> Stream?` | Open for appending, creating when absent |
| `stdout_stream() -> Stream` | Standard output |
| `stderr_stream() -> Stream` | Standard error |

A `Stream` has four methods:

| Method | Behavior |
| --- | --- |
| `read(n: int) -> List<byte>?` | Up to `n` bytes, or `none` at end of file |
| `write(data: List<byte>) -> int` | Bytes written |
| `flush() -> bool` | Flush buffered output |
| `close() -> bool` | Close the stream |

```pkl
import { write } from std.io

fn main() {
    write("hello\n")
    let s = stream_open_write("out.bin")
    if (let some(st) = s) {
        let n = st.write(bytes("data"))
        st.close()
        println(str(n))
    }
}
```

Output:

```text
hello
4
```

`std.io.write`, `writeln`, `writeErr`, and `writelnErr` wrap the standard streams and flush after each call.

## Arguments and processes

| Signature | Behavior |
| --- | --- |
| `args() -> List<string>` | Program arguments after the source path |
| `exit(code: int)` | Terminate with an exit status |
| `run_cmd(argv, cwd, envs, env_removes, stdin_bytes, max_out, timeout_ms, inherit_io)` | Run a command and capture its result |
| `run_spawn(argv, cwd, envs, env_removes, max_out)` | Start a command with stream handles |
| `proc_wait(h)`, `proc_running(h)`, `proc_code(h)` | Poll and wait for a spawned command |
| `proc_kill(h)` | Terminate a spawned command |
| `proc_out_read(h, n)`, `proc_err_read(h, n)` | Read captured output |
| `proc_in_write(h, b)`, `proc_in_close(h)` | Write to standard input |

`args()` excludes the source path:

```text
pklc run show.pkl alpha beta
```

gives `["alpha", "beta"]`.

`run_cmd` takes exactly eight arguments:

```pkl
let r = run_cmd(
    ["git", "status", "--short"],
    none,
    none,
    none,
    none,
    none,
    none,
    false,
)
```

The result is an option of a four-tuple `(code: int?, stdout: string, stderr: string, timed_out: bool)`. `code` is `none` when the child was killed by a signal or could not start. `max_out` limits captured stdout bytes. `timeout_ms` kills the child after the given time. `inherit_io` connects the child to the parent's standard streams instead of capturing them.

The eight-argument form is awkward for direct use. `std.process` provides `Proc`, `Result`, and `proc` wrappers with defaults. See [Process and environment](../stdlib/README.md).

## Time

| Signature | Behavior |
| --- | --- |
| `time_unix_ms() -> int` | Wall-clock time in milliseconds since the Unix epoch |
| `time_monotonic_ns() -> int` | Monotonic nanoseconds from an unspecified origin |

Use the monotonic clock for elapsed time and the Unix clock for timestamps. `std.time` adds duration and formatting helpers.

## Concurrency

| Signature | Behavior |
| --- | --- |
| `thread_spawn(body: fn()) -> int` | Start an OS thread, returning a handle |
| `thread_join(handle: int) -> bool` | Wait; `false` when the body failed |
| `thread_finished(handle: int) -> bool` | Non-blocking completion check |
| `thread_message(handle: int) -> string?` | Failure message when available |
| `thread_count() -> int` | Live task threads |
| `thread_current() -> int` | Current thread id |
| `sleep_ms(ms: int)` | Sleep the current thread |
| `thread_yield()` | Yield to the scheduler |

The `task { ... }` expression is sugar for a zero-argument spawned body and returns the same integer handle. `thread_join` waits for it.

Low-level synchronization and channel builtins are also in scope:

| Family | Functions |
| --- | --- |
| Mutex | `mutex_new()`, `mutex_lock(m)`, `mutex_trylock(m)`, `mutex_unlock(m)` |
| Condition variable | `cond_new()`, `cond_wait(c, m)`, `cond_signal(c)`, `cond_broadcast(c)` |
| Semaphore | `sem_new(permits)`, `sem_acquire(s, n)`, `sem_try_acquire(s, n)`, `sem_release(s, n)` |
| Atomic integer | `atomic_new(v)`, `atomic_load(a)`, `atomic_store(a, v)`, `atomic_add(a, d)`, `atomic_cas(a, expected, value)` |
| Once | `once_new()`, `once_done(o)`, `once_run(o, body)` |
| Channel | `channel_new(cap)`, `channel_send(ch, v)`, `channel_try_send(ch, v)`, `channel_recv(ch)`, `channel_try_recv(ch)`, `channel_close(ch)`, `channel_closed(ch)`, `channel_cap(ch)`, `channel_len(ch)` |

These operate on integer handles and `int` channel values. `std.thread` wraps them in `Task`, `Mutex`, `CondVar`, `Semaphore`, `AtomicInt`, `Once`, and `Channel` classes. Prefer the wrappers; see [Concurrency](../language/concurrency.md).

## Diagnostics and memory

| Signature | Behavior |
| --- | --- |
| `assert(cond: bool, message: string?)` | Abort the process when `cond` is false |
| `typeof(x) -> string` | Runtime type name of a value |
| `sizeof(T) -> int` | Size of a type in bytes |
| `gcCollect(force: bool)` | Run the collector, optionally ignoring the threshold |
| `gcAllocationsSinceGc() -> int` | Allocations since the last collection |
| `gcBytesSinceGc() -> int` | Bytes allocated since the last collection |
| `gcCollectionCount() -> int` | Completed collections |
| `gcSetThreshold(bytes: int)` | Allocation threshold that triggers a collection |

`assert` aborts with `fatal: <message>` and a nonzero exit. It is not catchable by `try`/`catch`. A failed `assert` inside a spawned thread aborts the whole process.

```pkl
fn main() {
    assert(1 + 1 == 2, "math is broken")
    println(typeof(3))
    println(typeof("x"))
}
```

Output:

```text
int
string
```

`alloc`, `free`, `view`, `memcpy`, and `memset` are available only inside an `unsafe` block. See [Unsafe code](../language/unsafe.md).

## Next

[Examples](../examples/README.md) contains complete programs.
