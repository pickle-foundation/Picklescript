# Command-line tools and logging

Parse long options and positionals, and record leveled log messages.

Modules on this page:

- [`std.cli`](#std-cli)
- [`std.logging`](#std-logging)

<a id="std-cli"></a>
## `std.cli`

A small command-line parser for long options and positionals.

```pkl
import * from std.cli
```

### Example

```pkl
import { ArgSpec, parse } from std.cli

fn main() {
    let spec = ArgSpec("demo")
    spec.flag("verbose", "print more")
    spec.option("name", "NAME", "name to greet")
    spec.positional("file")
    let p = parse(spec, ["--verbose", "--name", "ada", "input.txt"])
    println(str(p.flag("verbose")))
    println(p.value("name").unwrapOr("?"))
    println(p.positional(0).unwrapOr("?"))
    println(str(p.ok()))
}
```

Output:

```text
true
ada
input.txt
true
```

### `class ArgSpec`

What `parse` accepts. Build one with the fluent `flag`/`option` methods; declaration order is preserved for `helpText`.

| Member | Description |
| --- | --- |
| `var flags: Map<string, string>` | `--name` boolean flags, mapped to their help text. |
| `var options: Map<string, string>` | `--name VALUE` options, mapped to the value's metavar (`FILE`). |
| `var optionHelp: Map<string, string>` | Help text for each option, keyed like `options`. |
| `var positionalNames: List<string>` | Declared positionals, in order. |
| `var flagOrder: List<string>` | Flag names in declaration order. |
| `var optionOrder: List<string>` | Option names in declaration order. |
| `var description: string` | One-line summary shown at the top of `helpText` (`""` to omit). |
| `fn flag(name: string, help: string) -> ArgSpec` | Declare a boolean flag. Declaring the same name twice keeps the first help text and does not duplicate it in `helpText`. |
| `fn option(name: string, metavar: string, help: string) -> ArgSpec` | Declare an option that takes a value; `metavar` is how the value is spelled in `helpText` (`FILE`, `N`, ...). |
| `fn positional(name: string) -> ArgSpec` | Declare a positional, in order. Parsing rejects positionals beyond the declared count; it does not require all of them to be present. |

Additional signatures:

| Member |
| --- |
| `constructor(description: string)` |

### `class Parsed`

The result of `parse`. Query it with `flag`/`value`/`positional`; inspect `problems` (or `ok`) when the caller wants to report instead of trust.

| Member | Description |
| --- | --- |
| `var flags: Map<string, bool>` | Names of flags that were present. |
| `var values: Map<string, string>` | Option values by name; a repeated option keeps the last value. |
| `var positionalValues: List<string>` | Positionals in command-line order. |
| `var problems: List<string>` | Human-readable problems, in the order they were found. |
| `var helpWanted: bool` | `-h` or `--help` appeared. |
| `fn flag(name: string) -> bool` | Was `--name` present? |
| `fn value(name: string) -> string?` | The value of `--name`, or `none` when the option was absent (or when parsing stopped before reaching it). |
| `fn positional(i: int) -> string?` | The `i`-th positional, or `none` when there are fewer. |
| `fn positionals() -> List<string>` | Every positional, in order. |
| `fn wantsHelp() -> bool` | `-h` / `--help` asked for the usage text. |
| `fn ok() -> bool` | No problems were recorded. |
| `fn errorText() -> string` | All problems, one per line (empty when `ok`). |

Additional signatures:

| Member |
| --- |
| `constructor(spec: ArgSpec)` |
| `var spec: ArgSpec` |
| `fn addProblem(message: string)` |
| `fn addPositional(word: string)` |

### Functions

| Function | Description |
| --- | --- |
| `fn parse(spec: ArgSpec, argv: List<string>) -> Parsed` | Parse `argv` (program name excluded, as `std.os.argv` returns it) against `spec`. |
| `fn parseLong(out: Parsed, argv: List<string>, i: int) -> int` | Parse one `--name` / `--name=value` word at `argv[i]`; returns the index of the next word to read. |
| `fn padTo(s: string, width: int) -> string` | Pad `s` with spaces to `width` bytes. Help lines are ASCII, so byte length is the column width here. |
| `fn usageLine(prog: string, spec: ArgSpec) -> string` | `usage: prog [options] [input] [output]` - declared flags and options collapse into one `[options]` group, positionals keep their declared names. |
| `fn helpText(prog: string, spec: ArgSpec) -> string` | The full help text: description, blank line, usage line, then one indented line per flag and option. Ends with a newline when any item is listed. |


<a id="std-logging"></a>
## `std.logging`

A dependency-free logger with levels, in-memory records, and deterministic formatting.

```pkl
import * from std.logging
```

### Example

```pkl
import { Logger, Level } from std.logging

fn main() {
    let log = Logger(Level.Info)
    log.debug("hidden")
    log.info("started")
    log.warn("slow")
    println(str(log.count()))
    println(str(log.countOf(Level.Warn)))
    println(log.formatted())
}
```

Output:

```text
2
1
[INFO] started
[WARN] slow
```

### `enum Level`

Severity levels, ordered from most to least verbose.

| Variant |
| --- |
| `Debug` |
| `Info` |
| `Warn` |
| `Error` |

### `class Record`

One kept log line: severity, message, and the order it was accepted in.

| Member | Description |
| --- | --- |
| `fn name() -> string` | The uppercase level name. |
| `fn text() -> string` | The `"[LEVEL] message"` form (no trailing newline). |

Additional signatures:

| Member |
| --- |
| `constructor(level: Level, message: string, sequence: int)` |
| `var level: Level` |
| `var message: string` |
| `var sequence: int` |

### `class Logger`

An in-memory logger. `Logger(Level.Info)` keeps Info and above.

| Member | Description |
| --- | --- |
| `fn threshold() -> Level` | The current threshold (the lowest kept severity). |
| `fn setThreshold(threshold: Level)` | Replace the threshold; affects messages logged from now on. |
| `fn enabled(level: Level) -> bool` | Whether a message at `level` would be kept. |
| `fn log(level: Level, message: string) -> bool` | Record `message` at `level` when enabled. Returns whether it was kept. |
| `fn debug(message: string) -> bool` | `log(Level.Debug, message)`. |
| `fn info(message: string) -> bool` | `log(Level.Info, message)`. |
| `fn warn(message: string) -> bool` | `log(Level.Warn, message)`. |
| `fn error(message: string) -> bool` | `log(Level.Error, message)`. |
| `fn count() -> int` | How many messages have been recorded. |
| `fn isEmpty() -> bool` | Whether nothing has been recorded. |
| `fn dropped() -> int` | How many messages were dropped by the threshold since construction or `clear`. |
| `fn countOf(level: Level) -> int` | How many kept messages have severity `level`. |
| `fn records() -> List<Record>` | The recorded entries in acceptance order (a fresh list; the records themselves are shared). |
| `fn last() -> Record?` | The most recently kept record; `none` when empty. |
| `fn texts() -> List<string>` | Every kept line in `"[LEVEL] message"` form. |
| `fn formatted() -> string` | The kept lines joined with LF (no trailing newline); `""` when empty. |
| `fn clear()` | Drop every record, reset the sequence counter, and reset the dropped count. The threshold is kept. |

Additional signatures:

| Member |
| --- |
| `constructor(threshold: Level)` |
| `var minLevel: Level` |
| `var items: List<Record>` |
| `var next: int` |
| `var suppressed: int` |

### Functions

| Function | Description |
| --- | --- |
| `fn levelRank(level: Level) -> int` | The numeric rank of a level (Debug 0 .. Error 3). |
| `fn levelName(level: Level) -> string` | The uppercase name used in rendered output. |
| `fn lowerAscii(s: string) -> string` | ASCII-lowercase a level word (`Warn` and `warn` both parse). |
| `fn parseLevel(text: string) -> Level?` | Parse a level name case-insensitively; `none` for an unknown word. |

