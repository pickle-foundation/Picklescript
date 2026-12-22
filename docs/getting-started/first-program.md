# Your first program

Create a file named `hello.pkl`:

```pkl
fn main() {
    println("Hello, pickle!")
}
```

Run it from the same directory:

```text
pklc run hello.pkl
```

Output:

```text
Hello, pickle!
```

`main` is the entry point. It takes no arguments and returns nothing. Statements are separated by newlines. The braces are required even for a single statement.

## Check before you run

`pklc check` parses, resolves, and type-checks a program without running it:

```text
pklc check hello.pkl
```

A successful check prints `ok <path>` and exits 0. A failed check prints diagnostics and exits 1. This is the fastest way to catch a type error before a longer run.

## Build an executable

```text
pklc build hello.pkl
```

On Windows this writes `hello.exe` next to the source. On Linux it writes `hello`. Run it directly:

```text
.\hello.exe
```

The built program is self-contained. It does not need `pklc` or the repository at runtime.

Choose another output path with `-o`. The parent directory must already exist:

```text
pklc build hello.pkl -o hello-copy.exe
```

## Values and printing

`println` accepts values the runtime can render, including scalars, strings, lists, maps, and class or struct values. `print` does not add a newline.

```pkl
fn main() {
    let name = "Ada"
    let count = 3
    let ratio = 1.5
    println("name: " + name)
    println("count: " + str(count))
    println(format("%s has %s items", name, count))
    println(ratio)
}
```

Output:

```text
name: Ada
count: 3
Ada has 3 items
1.5
```

`+` concatenates strings. `str` converts an `int`, `float`, `bool`, `char`, or `List<byte>` to text. It does not accept a string, class, struct, enum, a list of another element type, or a map. Use `format` when mixing several values, and write a method or a `match` when rendering a user-defined type.

`format` uses `%s` placeholders:

```pkl
format("%s + %s = %s", 2, 3, 5)
```

## String interpolation

A string can embed an expression in braces:

```pkl
fn main() {
    let name = "pickle"
    println("hello, {name}!")
    println("two plus two is {2 + 2}")
}
```

Output:

```text
hello, pickle!
two plus two is 4
```

To write a literal brace, double it:

```pkl
println("{{name}} stays literal")
```

Output:

```text
{name} stays literal
```

Raw strings do not interpolate and do not process escapes:

```pkl
let path = r"C:\temp\{name}.txt"
```

## Command-line arguments

`args()` returns the arguments after the program name. It does not include the executable path.

```pkl
fn main() {
    let argv = args()
    if (len(argv) == 0) {
        println("usage: greet <name>")
        return
    }
    println("hello, " + argv[0])
}
```

```text
pklc run greet.pkl Ada
```

```text
hello, Ada
```

Exit with a status code using `exit`:

```pkl
fn main() {
    if (len(args()) == 0) {
        println("missing name")
        exit(1)
    }
    println("ok")
}
```

Run without arguments, this prints `missing name` and exits 1.

## Comments

```pkl
// A line comment.

/// A documentation comment. It is attached to the declaration below.
fn double(n: int) -> int {
    n * 2
}
```

Block comments start with `/*` and end with `*/`. They span lines and do not nest. `///` comments are used by the standard library reference and by editor tooling.

## Where to go next

- [Projects](projects.md) shows the directory layout and `pklc new`.
- [Language overview](../language/README.md) covers the type system and control flow.
- [Native libraries and C interop](../language/interop.md) shows how to build a DLL or shared object and expose functions to a host.
- [Builtins](../reference/builtins.md) lists `print`, `str`, `format`, `args`, and the other always-available functions.

## Next

[Projects](projects.md)
