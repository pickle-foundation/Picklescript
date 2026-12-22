# Core runtime

Programs use these modules for console output, process control, files, subprocesses, and time.

Modules on this page:

- [`std.io`](#std-io)
- [`std.os`](#std-os)
- [`std.fs`](#std-fs)
- [`std.process`](#std-process)
- [`std.time`](#std-time)

<a id="std-io"></a>
## `std.io`

Standard output and standard error helpers, plus the standard input surface. Each write function returns the number of bytes written. `readLine`, `readAll` and `stdinStream` read from one shared buffered reader, so two helpers never race for the same bytes. Reading returns `none` at end of input, and an empty line is `some("")`.

```pkl
import * from std.io
```

### Example

```pkl
import { writeln } from std.io

fn main() {
    println(str(writeln("hello")))
}
```

Output:

```text
hello
6
```

### Functions

| Function | Description |
| --- | --- |
| `fn write(text: string) -> int` | Write `text` bytes to the standard output stream; returns bytes written. |
| `fn writeln(text: string) -> int` | `text` followed by a newline on the standard output stream. |
| `fn writeErr(text: string) -> int` | Write `text` bytes to the standard error stream; returns bytes written. |
| `fn writelnErr(text: string) -> int` | `text` followed by a newline on the standard error stream. |
| `fn stdinStream() -> Stream` | A stream over the shared standard-input reader. |
| `fn readLine() -> string?` | One line without its terminator, or `none` at end of input. A `\r\n` terminator is reported as `\n`; an empty line is `some("")`. |
| `fn readAll() -> string` | Everything left on standard input as one string; `""` at end of input. Reads in 8 KiB chunks. |

Example: a filter that uppercases each line.

```pkl
import { readLine, writeln } from std.io

fn main() {
    while (true) {
        match (readLine()) {
            case some(line) -> println(line.toUpper())
            case none -> break
        }
    }
}
```


<a id="std-os"></a>
## `std.os`

Process-level helpers: command-line arguments, process exit, the current directory, and the host the program runs on.

```pkl
import * from std.os
```

### Functions

| Function | Description |
| --- | --- |
| `fn argv() -> List<string>` | The program's command-line arguments (`List<string>`, program name excluded). |
| `fn exitWith(code: int)` | Terminate the process with `code`. |
| `fn currentDir() -> string?` | The current working directory, or `none`. |
| `fn env(name: string) -> string?` | One environment variable, or `none` when it is unset or empty. Names are case-insensitive on Windows, as the host defines them, and case-sensitive elsewhere. |
| `fn envAll() -> List<string>` | Every environment entry as `NAME=value`. Windows entries that name a drive's current directory (they begin with `=`) are skipped. |
| `fn homeDir() -> string?` | The user's home directory, or `none`. |
| `fn tempDir() -> string` | The directory for temporary files, normally `TEMP`/`TMP` on Windows and `/tmp` (or `TMPDIR`) elsewhere. |
| `fn hostname() -> string` | The machine name; `""` when it cannot be read. |
| `fn platformName() -> string` | `"windows"`, `"linux"`, or a best-effort name for another host. |
| `fn platformArch() -> string` | `"x64"`, `"arm64"` or `"riscv64"`. |
| `fn cpuCount() -> int` | The number of logical processors; at least 1. |
| `fn pageSize() -> int` | The system page size in bytes. |

There is no environment setter. A child process gets its own environment through `std.process.Proc.withEnv`.


<a id="std-fs"></a>
## `std.fs`

Whole-file and stream I/O, plus path helpers. Every path helper accepts `/` and `\` and returns `/`, so a native Windows path from `Dir.list` can be passed straight back into any helper. Failures are returned as `none` or `false` rather than thrown.

```pkl
import * from std.fs
```

### Example

```pkl
import { Path, File, Dir, pathJoin } from std.fs

fn main() {
    let p = Path("data/reports/../summary.txt")
    println(p.normalize())
    println(p.name())
    println(p.extension().unwrapOr("none"))

    let dir = "pkl_doc_fs"
    if (Dir(dir).create()) {
        let f = File(pathJoin(dir, "note.txt"))
        println(str(f.write("first\n")))
        println(str(f.append("second\n")))
        println(f.read().unwrapOr("").splitLines()[0])
        println(str(f.remove()))
        println(str(Dir(dir).remove()))
    }
}
```

Output:

```text
data/summary.txt
summary.txt
txt
true
true
first
true
true
```

### `class Path`

A path wrapper. Input may use `/` or `\`; results always use `/`.

| Member | Description |
| --- | --- |
| `fn text() -> string` | The path as text. |
| `fn join(rel: string) -> Path` | `this` joined with `rel`. |
| `fn name() -> string` | The final segment. |
| `fn dir() -> string` | The parent directory portion. |
| `fn extension() -> string?` | The extension without the dot. |
| `fn normalize() -> string` | The lexically normalized path (`.`/`..` resolved, repeated separators collapsed), with `/` as the separator. |
| `fn absolute() -> string` | The absolute form (relative paths joined to the current directory), with `/` as the separator. |
| `fn exists() -> bool` | Whether the path exists on disk. |
| `fn stat() -> Stat?` | Metadata for the path; `none` when it cannot be examined. |

Additional signatures:

| Member |
| --- |
| `constructor(path: string)` |
| `var p: string` |

### `class Stat`

Metadata returned by `stat`, `File.stat`, `Dir.stat` and `Path.stat`.

| Member | Description |
| --- | --- |
| `fn isFile() -> bool` | Whether the target is a regular file. |
| `fn isDir() -> bool` | Whether the target is a directory. |
| `fn isSymlink() -> bool` | Whether the path itself is a symlink, dangling or not. |
| `fn mode() -> int` | The permission bits. On Windows the value is synthesized from the read-only attribute: `0o444`/`0o666` for files, `0o555`/`0o777` for directories, `0o777` for links. |
| `fn modified() -> int` | The last-modified time in Unix milliseconds. |

Additional signatures:

| Member |
| --- |
| `var sizeBytes: int` |
| `var modeBits: int` |
| `var kind: int` |
| `var modifiedMs: int` |
| `var symlink: bool` |

`kind` is `0` for a regular file, `1` for a directory, `2` for a symlink and `3` for anything else. A symlink always reports kind `2`; size, mode and time describe its target when the target resolves, and the link itself when it is dangling.

### `class File`

A whole-file wrapper bound to one path.

| Member | Description |
| --- | --- |
| `fn path() -> string` | The bound path. |
| `fn read() -> string?` | The whole file's bytes as a string; `none` when unreadable. |
| `fn write(text: string) -> bool` | Overwrite the file; `false` when the write fails. |
| `fn append(text: string) -> bool` | Append `text` to the file, creating it when absent; `false` when the file cannot be opened or the write is short. |
| `fn copy(dest: string) -> bool` | Copy this file's bytes to `dest`, overwriting it; `false` on any failure. |
| `fn move(dest: string) -> bool` | Move this file to `dest`. Uses an atomic rename when both paths are on one filesystem and falls back to copy then delete across filesystems. |
| `fn replace(dest: string) -> bool` | Rename this file onto `dest`, replacing it atomically when both paths are on one filesystem. |
| `fn remove() -> bool` | Remove the file (or empty directory); `false` when it cannot be. |
| `fn openRead() -> Stream?` | A buffered read stream; `none` when the file cannot be opened. |
| `fn openWrite() -> Stream?` | A buffered create-or-truncate stream; `none` when the file cannot be opened. |
| `fn openAppend() -> Stream?` | A buffered append stream; `none` when the file cannot be opened. |
| `fn stat() -> Stat?` | Metadata for the file; `none` when it cannot be examined. |
| `fn mode() -> int?` | The permission bits, or `none`. |
| `fn setMode(mode: int) -> bool` | Set the permission bits; see `setPermissions`. |

Additional signatures:

| Member |
| --- |
| `constructor(path: string)` |
| `var p: string` |
| `fn exists() -> bool` |

### `class Dir`

A directory wrapper bound to one path.

| Member | Description |
| --- | --- |
| `fn path() -> string` | The bound path. |
| `fn list() -> List<string>?` | Full child paths with `/` as the separator; `none` when unreadable/missing. |
| `fn create() -> bool` | Create the directory (single level; fails when it already exists). |
| `fn createAll() -> bool` | Create the directory and every missing parent, like `mkdir -p`. |
| `fn remove() -> bool` | Remove the empty directory; `false` when it cannot be. |
| `fn removeAll() -> bool` | Remove the directory and everything under it. A symlink is removed as a link, never followed. |
| `fn stat() -> Stat?` | Metadata for the directory; `none` when it cannot be examined. |

Additional signatures:

| Member |
| --- |
| `constructor(path: string)` |
| `var p: string` |
| `fn exists() -> bool` |

### `class FileLock`

An advisory whole-file lock. The owner is the process: on POSIX a second `flock` on another descriptor fails, and on Windows a second `LockFileEx` fails.

| Member | Description |
| --- | --- |
| `static fn tryExclusive(path: string) -> FileLock?` | Take an exclusive lock, creating the file when absent; `none` when another holder has it. |
| `static fn tryShared(path: string) -> FileLock?` | Take a shared lock; other shared holders may hold it too. |
| `fn release() -> bool` | Release the lock and close the handle. Idempotent. |

### Functions

| Function | Description |
| --- | --- |
| `fn pathJoin(a: string, b: string) -> string` | Join two path segments with a single `/`. Either input may use `\`; the result uses `/`. |
| `fn pathName(p: string) -> string` | The final path segment of `p` (trailing separators ignored); `""` when the path is empty or all separators. Both `/` and `\` are recognized. |
| `fn pathDir(p: string) -> string` | The directory portion of `p` (trailing separators ignored), or `""` when it has no separator. Both `/` and `\` are accepted; the result uses `/`. |
| `fn pathExtension(p: string) -> string?` | The extension of `p` without the dot: `"gz"` for `"a.tar.gz"`, `""` for `"a."`, and `none` for a name with no dot or a dotfile such as `".gitignore"`. |
| `fn pathNormalize(p: string) -> string` | Lexically normalize `p`: collapse repeated separators, drop `.` segments, apply `..` to the preceding segment, keep a leading separator, and map the empty result to `.` (or `/` for an absolute path). Both `/` and `\` are accepted; the result uses `/`. A drive prefix such as `C:` is a root that `..` cannot pop. |
| `fn pathAbsolute(p: string) -> string` | The absolute form of `p`: an already-absolute path is normalized in place, a relative one is joined to the current directory first. The result uses `/`. |
| `fn stat(path: string) -> Stat?` | Metadata for `path`; `none` when it cannot be examined. |
| `fn isSymlink(path: string) -> bool` | Whether `path` itself is a symlink, with no follow. A dangling link answers `true`. |
| `fn setPermissions(path: string, mode: int) -> bool` | Change the permission bits, following symlinks. On Windows only the owner-write bit is stored, as the read-only attribute. |
| `fn createSymlink(target: string, link: string, directory: bool) -> bool` | Create `link` pointing at `target`. `directory` marks a directory link, which Windows needs and POSIX ignores. Windows needs developer mode or SeCreateSymbolicLinkPrivilege and returns `false` without it. |
| `fn readLink(path: string) -> string?` | The target text of a symlink, or `none` when `path` is not a link. POSIX returns the stored target; Windows returns the resolved final path. |
| `fn replaceFile(source: string, dest: string) -> bool` | Rename `source` onto `dest`, replacing `dest` atomically when both are on one filesystem. |
| `fn createTempFile(prefix: string) -> string?` | Create an empty temp file under `tempDir()`; the caller owns and removes it. |
| `fn createTempDir(prefix: string) -> string?` | Create a temp directory under `tempDir()`; the caller owns and removes it. |
| `fn createAll(path: string) -> bool` | Create `path` and every missing parent. An existing directory is success; an existing file is failure. |
| `fn removeAll(path: string) -> bool` | Remove `path` and everything under it. A symlink is removed as a link, never followed. Refuses the root, a drive root, `.` and `..`. |

### Example

Create a temp file, read its metadata, and remove it again. `mode()` reports the permission bits; on Windows it is synthesized from the read-only attribute.

```pkl
import { createTempFile, removeAll, stat } from std.fs

fn main() {
    match (createTempFile("demo")) {
        case some(path) -> {
            match (stat(path)) {
                case some(s) -> println(str(s.sizeBytes) + " " + str(s.mode()))
                case none -> println("no stat")
            }
            println(str(removeAll(path)))
        }
        case none -> println("no temp file")
    }
}
```

Output on Windows:

```text
0 438
true
```


<a id="std-process"></a>
## `std.process`

Run a child process, capture its output, or manage it as a handle.

```pkl
import * from std.process
```

### Example

```pkl
import { Proc, shSplit } from std.process

fn main() {
    let r = Proc(["git", "--version"]).run()
    println(str(r.ok()))
    println(str(r.firstLine().startsWith("git version")))

    let words = shSplit("run --name \"ada lovelace\" --verbose")
    println(str(len(words)))
    println(words[1])
}
```

Output:

```text
true
true
4
--name
```

### `class Result`

The outcome of a captured command: exit code (`none` for a signal death or spawn failure), stdout, stderr, and whether a timeout fired.

| Member | Description |
| --- | --- |
| `fn ok() -> bool` | Whether the program exited successfully (`code == 0`). |
| `fn exitCode() -> int?` | The exit code as `int?`; `none` when it was not captured. |
| `fn stdout() -> string` | Captured stdout. |
| `fn stderr() -> string` | Captured stderr. |
| `fn timedOut() -> bool` | Whether the run hit its timeout (child was killed). |
| `fn firstLine() -> string` | The first line of stdout, or `""` when there is none. |
| `fn lines() -> List<string>` | stdout split into lines (trailing `\r` stripped, no trailing blank). |

Additional signatures:

| Member |
| --- |
| `constructor(c: int?, o: string, e: string, t: bool)` |
| `var code: int?` |
| `var out: string` |
| `var err: string` |
| `var timed_out: bool` |

### `class Proc`

A subprocess builder: capture by default (`run`/`runOk`/`output`), configurable working dir, environment, stdin bytes, and timeout.

| Member | Description |
| --- | --- |
| `fn setCwd(dir: string) -> Proc` | Run in `dir` instead of the current directory. |
| `fn withEnv(k: string, v: string) -> Proc` | Set an environment variable for the child (applied after removals). |
| `fn withoutEnv(k: string) -> Proc` | Remove an environment variable inherited by the child. |
| `fn withStdin(b: List<byte>?) -> Proc` | Feed `b` to the child's stdin; `none` keeps standard input null. |
| `fn withTimeout(ms: int) -> Proc` | Kill the child after `ms` milliseconds (unit test / watchdog use). |
| `fn run() -> Result` | Run to completion and capture the outcome (`Result` always). |
| `fn runOk() -> bool` | Whether a capture run exited successfully. |
| `fn output() -> Result` | Capture run (alias kept for reads like `process.exitCode`). |

Additional signatures:

| Member |
| --- |
| `constructor(argv: List<string>)` |
| `var argv: List<string>` |
| `var cwd: string?` |
| `var envs: Map<string, string>?` |
| `var env_removes: List<string>?` |
| `var stdin_bytes: List<byte>?` |
| `var timeout_ms: int?` |

### Functions

| Function | Description |
| --- | --- |
| `fn splitLines(s: string) -> List<string>` | Split `s` into lines on `\n`, stripping one trailing `\r` per line. Slices at newline boundaries, which are ASCII bytes, so UTF-8 content survives. |
| `fn appendScalar(tok: string, b: List<byte>, i: int) -> (string, int)` | Copy the scalar starting at byte offset `i` of `b` onto `tok`, returning the new token and the next offset. Malformed sequences become U+FFFD. |
| `fn u8str(cp: int) -> string` | The UTF-8 string for a scalar code point (via the shared writer). |
| `fn proc(argv: List<string>) -> Result` | Capture `argv` (current directory, null stdin, no timeout). |
| `fn git(root: string, args: List<string>) -> Result` | `git` in `root`: `git(root, ["log", "--name-only", ...])`. |
| `fn currentDir() -> string?` | The current working directory, or `none`. |
| `fn shSplit(line: string) -> List<string>` | Split a command line into argv honoring single/double quotes (shell-like, no escapes). Malformed UTF-8 bytes decode as U+FFFD. |
| `fn pipe(commands: List<List<string>>) -> Result` | Run `commands` left to right, feeding each stage's stdout to the next stage's stdin (buffered via captures). Returns the last stage's result, or the first failure as soon as it happens. |


<a id="std-time"></a>
## `std.time`

Wall-clock and monotonic time, plus `Duration`, `Instant`, and `Timestamp` value types.

```pkl
import * from std.time
```

### Example

```pkl
import { Duration, Instant, Timestamp } from std.time

fn main() {
    let d = Duration.fromSeconds(90)
    println(d.toString())
    println(str(d.asMillis()))

    let start = Instant.now()
    let end = start.add(Duration.fromNanos(1000))
    println(str(end.since(start).asNanos()))

    let t = Timestamp.parse("2024-02-29T12:34:56.789Z").unwrap()
    println(t.format())
    println(str(t.weekday()))
}
```

Output:

```text
90s
90000
1000
2024-02-29T12:34:56.789Z
4
```

### `class Duration`

A signed span of time, stored as whole nanoseconds.

| Member | Description |
| --- | --- |
| `var ns: int` | The span in nanoseconds; negative values are valid. |
| `static fn zero() -> Duration` | The zero span. |
| `fn asNanos() -> int` | The span in nanoseconds, exactly. |
| `fn asMillis() -> int` | Whole milliseconds, truncated toward zero. |
| `fn asSeconds() -> int` | Whole seconds, truncated toward zero. |
| `fn abs() -> Duration` | The same span with a non-negative sign. |
| `fn compare(other: Duration) -> int` | -1, 0, or 1 as this span is shorter than, equal to, or longer than `other`. |
| `fn toString() -> string` | Decimal seconds: the largest exact form is `3s`, a fractional span is `1.5s`, and trailing fraction zeros are trimmed. Negative spans carry a leading `-`. |

Additional signatures:

| Member |
| --- |
| `constructor(ns: int)` |
| `static fn fromNanos(n: int) -> Duration` |
| `static fn fromMillis(ms: int) -> Duration` |
| `static fn fromSeconds(s: int) -> Duration` |
| `static fn fromMinutes(m: int) -> Duration` |
| `static fn fromHours(h: int) -> Duration` |
| `fn isZero() -> bool` |
| `fn isNegative() -> bool` |
| `fn add(other: Duration) -> Duration` |
| `fn sub(other: Duration) -> Duration` |
| `fn mul(factor: int) -> Duration` |

### `class Instant`

A point on the monotonic clock. `Instant.now()` never goes backwards, so `elapsed()` is safe across system-clock adjustments.

| Member | Description |
| --- | --- |
| `var ns: int` | Nanoseconds from the (unspecified) monotonic origin. |
| `static fn now() -> Instant` | The current monotonic point. |
| `fn elapsed() -> Duration` | Time from this point to now. |
| `fn since(earlier: Instant) -> Duration` | Time from `earlier` to this point. |
| `fn compare(other: Instant) -> int` | -1, 0, or 1 as this point is earlier than, equal to, or later than `other`. |

Additional signatures:

| Member |
| --- |
| `constructor(ns: int)` |
| `fn asNanos() -> int` |
| `fn add(d: Duration) -> Instant` |
| `fn sub(d: Duration) -> Instant` |

### `class Timestamp`

A UTC point on the civil calendar, stored as milliseconds since the Unix epoch.

| Member | Description |
| --- | --- |
| `var ms: int` | Milliseconds since 1970-01-01T00:00:00Z; negative before the epoch. |
| `static fn now() -> Timestamp` | The current wall-clock time, truncated to the millisecond. |
| `static fn parse(text: string) -> Timestamp?` | Parse ISO-8601 UTC text. Accepted forms: YYYY-MM-DD YYYY-MM-DDTHH:MM[:SS][.fraction][Z] with `T` or a space as the date/time separator, 1..9 fraction digits (truncated to milliseconds), and an optional trailing `Z`. `none` is returned for anything else, including out-of-range fields and dates that do not exist (`2023-02-29`). A numeric UTC offset (`+01:00`) is rejected rather than silently treated as UTC. |
| `fn toSeconds() -> int` | Whole seconds since the epoch, truncated toward the epoch. |
| `fn millis() -> int` | The millisecond field, 0..999. |
| `fn weekday() -> int` | ISO weekday: 1 = Monday .. 7 = Sunday. |
| `fn since(other: Timestamp) -> Duration` | Time from `other` to this point; negative when this point is earlier. |
| `fn compare(other: Timestamp) -> int` | -1, 0, or 1 as this point is earlier than, equal to, or later than `other`. |
| `fn format() -> string` | `YYYY-MM-DDTHH:MM:SS.mmmZ`. |

Additional signatures:

| Member |
| --- |
| `constructor(ms: int)` |
| `static fn fromMillis(ms: int) -> Timestamp` |
| `static fn fromSeconds(s: int) -> Timestamp` |
| `fn toMillis() -> int` |
| `fn year() -> int` |
| `fn month() -> int` |
| `fn day() -> int` |
| `fn hour() -> int` |
| `fn minute() -> int` |
| `fn second() -> int` |
| `fn add(d: Duration) -> Timestamp` |
| `fn addMillis(ms: int) -> Timestamp` |
| `fn toString() -> string` |

### Functions

| Function | Description |
| --- | --- |
| `fn floorDiv(a: int, b: int) -> int` | `a / b` rounded toward negative infinity. `b` must be positive; every caller in this module divides by a positive constant (a day, a year). |
| `fn floorMod(a: int, b: int) -> int` | `a % b` in `[0, b)`. `b` must be positive. |
| `fn daysFromCivil(y0: int, m: int, d: int) -> int` | Days since 1970-01-01 for the civil date `y-m-d` (Howard Hinnant's `days_from_civil`). Valid for any `y` the caller can name, including years before 1970; no calendar validation is done here. |
| `fn civilFromDays(z0: int) -> (int, int, int)` | The civil date for `z` days since 1970-01-01 (Hinnant's `civil_from_days`), as `(year, month, day)`. |
| `fn isLeapYear(y: int) -> bool` | Whether `y` is a leap year in the proleptic Gregorian calendar. |
| `fn daysInMonth(y: int, m: int) -> int` | Days in month `m` of year `y`; `m` is assumed to be 1..12. |
| `fn civilOf(ms: int) -> (int, int, int, int, int, int, int)` | Split milliseconds since the epoch into `(year, month, day, hour, minute, second, millisecond)`, all UTC. |
| `fn byteAt(b: List<byte>, i: int) -> int` | Byte `i` of `b` as an `int`, or -1 when out of range. |
| `fn readDigits(b: List<byte>, i: int, n: int) -> int` | Read exactly `n` ASCII digits at `i` as an `int`; -1 when the span is out of range or holds anything but a digit. |
| `fn unixMillis() -> int` | Wall-clock milliseconds since the Unix epoch, UTC. Follows the system clock, so it can step backwards; use `Instant` to measure spans. |
| `fn monotonicNanos() -> int` | Monotonic nanoseconds from an unspecified origin. Only differences within one process are meaningful. |

Additional signatures:

| Function |
| --- |
| `fn pad2(n: int) -> string` |
| `fn pad3(n: int) -> string` |
| `fn pad4(n: int) -> string` |

