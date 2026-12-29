# Syntax

A PickleScript source file uses UTF-8 and the `.pkl` extension. This page covers the shape of a file, the literals, and the operators. Types and declarations have their own pages.

## File structure

A file may begin with a module declaration. After it come imports and then declarations. A program needs a `main` function.

```pkl
module hello

import { repeat } from std.text.format

const GREETING: string = "hello"

fn main() {
    println(repeat(GREETING + " ", 3))
}
```

Output:

```text
hello hello hello
```

`module hello` names the module. The path used to import the file must match that name. See [Modules](modules.md).

## Comments

```pkl
// A line comment.

/// A documentation comment. It attaches to the declaration below.

/* A block comment.
   It can span lines. */
```

Line comments start with `//`. A comment that starts with `///` is a documentation comment; the standard library reference is generated from them. Block comments start with `/*` and end with `*/`. Block comments do not nest.

## Identifiers and keywords

An identifier starts with a letter or `_` and continues with letters, digits, or `_`. PickleScript is case-sensitive.

These words are reserved:

```text
module import class struct enum interface fn constructor property
get set static override let var const public private protected
if else while for in break continue return match case
true false none async await task channel unsafe extends implements
is as from this super init deinit operator try catch finally throw
```

`abstract` and `final` are contextual modifiers rather than reserved words.

A reserved word cannot be used as a name. A declaration that tries reports `found reserved word `<word>`` at that position and is skipped, and the rest of the file still parses. A few words that are keywords in expressions, such as `get`, `set`, `init`, `deinit`, `task`, and `channel`, are accepted as names in declaration positions anyway.

## Integer literals

| Form | Example | Value |
| --- | --- | --- |
| Decimal | `255` | 255 |
| Hexadecimal | `0xFF` | 255 |
| Binary | `0b1111` | 15 |
| Octal | `0o17` | 15 |
| With underscores | `1_000_000` | 1000000 |

Integer literals are 64-bit signed values. `int` is an alias for that type.

## Float literals

```pkl
1.5
2.5e3
15e2
.5
1_000.25
```

Floats are 64-bit. An exponent may use `e` or `E`. Underscores may separate digits in the integer part, the fraction, or the exponent, as in `1_000.000_25`, which is `1000.00025`.

## Boolean and character literals

```pkl
true
false
'A'
'\n'
'\u{1F955}'
```

A character is a single Unicode scalar written in single quotes. Character escapes are `\n`, `\t`, `\r`, `\\`, `\'`, `\"`, `\0`, and `\u{...}`.

## String literals

A string is written in double quotes. Strings are UTF-8 and support interpolation with braces:

```pkl
let name = "pickle"
println("hello, {name}")
println("two plus two is {2 + 2}")
```

To write a literal brace, double it:

```pkl
println("{{name}} stays literal")
```

Output:

```text
{name} stays literal
```

String escapes are `\n`, `\t`, `\r`, `\\`, `\"`, `\{`, `\}`, `\0`, and `\u{...}`.

### Raw strings

A raw string starts with `r"` and ends at the next `"`. It does not interpolate and does not process escapes:

```pkl
let path = r"C:\temp\{name}.txt"
println(path)
```

Output:

```text
C:\temp\{name}.txt
```

### Multiline strings

Three double quotes open a multiline string. It ends at the next `"""`. Indentation and newlines are preserved exactly, so the opening delimiter should be followed immediately by the first line if you do not want a leading blank line.

```pkl
let text = """first
second
third"""
println(text)
```

Output:

```text
first
second
third
```

Multiline strings support interpolation and escapes. There is no automatic indentation trimming.

## Collection literals

```pkl
let list = [1, 2, 3]
let empty = []
let map = {"a": 1, "b": 2}
let pair = (1, "two")
let unit = ()
```

A list literal uses square brackets. A map literal uses braces with `key: value` entries. A tuple uses parentheses and needs at least two elements, or none for the unit value. Map keys must be hashable; see [Collections](collections.md).

## Blocks and statements

A block is a pair of braces. Statements are separated by newlines. Semicolons are not statement separators; the parser expects the end of the line.

```pkl
fn main() {
    let a = 1
    let b = 2
    println(a + b)
}
```

Braces are required even for a single statement. A block evaluates to its last expression, which is how functions return values without `return`.

```pkl
fn double(n: int) -> int {
    n * 2
}
```

## Operators

From lowest to highest precedence:

| Precedence | Operators | Notes |
| --- | --- | --- |
| 1 | `\|\|`, `??` | Logical or, null coalescing |
| 2 | `&&` | Logical and |
| 3 | `\|` | Bitwise or |
| 4 | `^` | Bitwise xor |
| 5 | `&` | Bitwise and |
| 6 | `==`, `!=`, `<`, `<=`, `>`, `>=`, `in` | Comparison and membership |
| 7 | `..`, `..=` | Range construction (binds tighter than `in`) |
| 7 | `<<`, `>>` | Shifts |
| 8 | `+`, `-` | Addition, subtraction, string concatenation |
| 9 | `*`, `/`, `%` | Multiplication, division, remainder |
| 10 | `**` | Power, right associative |
| 0 | `..`, `..=` | Range, binds loosest |

`&&` and `||` short-circuit. `+` concatenates two strings and adds two numbers. It does not mix them; convert with `str` or `format`.

```pkl
println(2 + 3 * 4)
println((2 + 3) * 4)
println(2 ** 3 ** 2)
println(1 << 2 + 1)
println(true || false && false)
```

Output:

```text
14
20
512
8
true
```

### Assignment

```pkl
var n = 1
n = n + 1
n += 2
n -= 1
n *= 3
n /= 2
n %= 5
n <<= 1
n >>= 1
n &= 3
n |= 4
n ^= 1
```

`let` binds once and cannot be reassigned. `var` can be reassigned. Compound assignment is available for every arithmetic and bitwise operator above. There is no `++` or `--`.

### Ranges

`a..b` is an exclusive range and `a..=b` is inclusive. Ranges are values with a length and are used by `for`:

```pkl
println(str(len(0..4)))
println(str(len(0..=4)))
for (n in 1..=3) {
    println(str(n))
}
```

Output:

```text
4
5
1
2
3
```

A range is not a list, but `in` tests range membership directly. Inclusive and
exclusive ranges both work:

```pkl
let x = 5
if (x >= 0 && x < 10) {
    println("in range")
}
```

### Membership

`in` works on a list, a map, and a string:

```pkl
println(str(3 in [1, 2, 3]))
println(str("ell" in "hello"))
println(str("a" in {"a": 1}))
```

Output:

```text
true
true
true
```

For a map, `in` tests keys.

### Casts and type tests

```pkl
let value: Node = Leaf("x")
println(str(value is Leaf))
let leaf = value as Leaf
let maybeLeaf = value as? Leaf
```

`is` tests a type and produces a `bool`. `as` is an unchecked cast and fails at runtime if the value is not that type. `as?` is a checked cast that produces an optional value. See [Types](types.md).

### Optional access

`?.` accesses a member through an optional and produces an optional. `?` unwraps an optional and aborts if it is `none`. `??` supplies a fallback.

```pkl
let user: User? = findUser()
println(user?.name ?? "anonymous")
```

### Unary operators

| Operator | Meaning |
| --- | --- |
| `-x` | Numeric negation |
| `!x` | Logical not |
| `~x` | Bitwise not |
| `*p` | Pointer dereference, unsafe code only |
| `&x` | Address of, unsafe code only |

## Type annotations

A colon introduces a type after a name or expression:

```pkl
let count: int = 3
let name: string = "pickle"
let maybe: int? = none
let numbers: List<int> = [1, 2, 3]
let table: Map<string, int> = {"a": 1}
```

Annotations are optional when the compiler can infer the type. A `var` declared without an initializer must be assigned on every path before it is read; see [Variables](variables.md).

## Next

[Types](types.md) explains the type system behind these literals.
