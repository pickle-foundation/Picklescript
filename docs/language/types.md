# Types

PickleScript is statically typed. Every expression has a type the compiler knows before the program runs. This page covers the built-in types, the composite types, and the conversions between them.

## Primitive types

| Type | Size | Description |
| --- | --- | --- |
| `int` | 8 bytes | Signed 64-bit integer |
| `float` | 8 bytes | IEEE 754 double precision |
| `bool` | 1 byte | `true` or `false` |
| `char` | 4 bytes | One Unicode scalar value |
| `byte` | 1 byte | Small integer used by byte-oriented APIs |
| `string` | pointer | Immutable UTF-8 text |
| `()` | 0 bytes | The unit type, written as empty parentheses |

There is no separate signed and unsigned integer type. There is also no 32-bit integer type. Use `byte` when an API asks for it; its arithmetic is integer arithmetic, and casts do not range-check.

### Text is bytes

A `string` is UTF-8. `len(s)` counts bytes, not characters, and `s[i]` returns the byte at that index as a `byte`. Use `s.chars()` to get a `List<string>` of single-character strings.

```pkl
let s = "héllo"
println(str(len(s)))
println(str(s[1] as int))
println(str(len(s.chars())))
println(s.chars()[1])
```

Output:

```text
6
195
5
é
```

`str(bytes)` decodes a `List<byte>` as UTF-8. `bytes(s)` goes the other way:

```pkl
println(str(bytes("abc")))
println(str(len(bytes("héllo"))))
```

Output:

```text
abc
6
```

See [Strings](strings.md) for the string methods.

## Numeric conversions

There are no implicit numeric conversions. An `int` is not a `float`, and a `float` is not an `int`. Use `as`:

```pkl
let f: float = 3 as float
let i: int = 3.9 as int
println(str(f))
println(str(i))
```

Output:

```text
3
3
```

Casting a float to an int truncates toward zero. Integer division also truncates:

```pkl
println(str(7 / 2))
println(str(-7 / 2))
println(str(7 % 3))
```

Output:

```text
3
-3
1
```

Mixing an `int` and a `float` in one arithmetic expression is a type error. Convert one side first.

## Type tests and casts

| Form | Result | Behavior |
| --- | --- | --- |
| `x is T` | `bool` | Tests the runtime type |
| `x as T` | `T` | Unchecked cast, aborts at runtime on mismatch |
| `x as? T` | `T?` | Checked cast, `none` on mismatch |

```pkl
let value: Node = Leaf("x")
println(str(value is Leaf))
let leaf = value as Leaf
println(leaf.label())
let maybe = value as? Leaf
println(str(maybe.isSome()))
```

`as` on a mismatched class cast is a runtime failure, not a catchable exception. Prefer `is` with a guarded branch or `as?` when the type is not known.

## Collections

| Type | Literal | Description |
| --- | --- | --- |
| `List<T>` | `[1, 2, 3]` | Ordered, growable sequence |
| `Map<K, V>` | `{"a": 1}` | Key-value table with hashable keys |
| `(A, B, ...)` | `(1, "two")` | Fixed-size tuple |

```pkl
let numbers: List<int> = [1, 2, 3]
let table: Map<string, int> = {"a": 1, "b": 2}
let pair: (int, string) = (1, "two")
```

Elements are accessed with `[]`. A tuple is indexed by position. A map is indexed by key.

```pkl
println(str(numbers[0]))
println(str(table["a"]))
println(str(pair[0]) + " " + pair[1])
```

Map keys may be `int`, `float`, `bool`, `char`, `byte`, `string`, `List<T>`, `Map<K, V>`, a tuple, an option, a class, a struct, or an enum. Keys use the same equality as `==`: lists, maps, tuples, options, structs, enums and scalars compare structurally, while classes and interfaces compare by identity. Float keys treat `-0.0` and `0.0` as equal and never match NaN. Options compare structurally too (`opt == none`, `some` payload equality). See [Collections](collections.md) for the full API.

## Options

`T?` is shorthand for `Option<T>`. A value of that type either contains a `T` or is `none`.

```pkl
fn half(n: int) -> int? {
    if (n % 2 == 0) {
        return n / 2
    }
    none
}
```

Unwrap an option in one of these ways:

| Form | Behavior |
| --- | --- |
| `if (let some(v) = x)` | Branch when a value is present |
| `if (let none = x)` | Branch when no value is present |
| `x.unwrapOr(fallback)` | Return the value or a fallback |
| `x ?? fallback` | Same as `unwrapOr` |
| `x?` | Unwrap or abort at runtime |
| `x?.member` | Access a member through the option |
| `x.isSome()`, `x.isNone()` | Test presence |
| `x.map(f)`, `x.flatMap(f)`, `x.filter(f)` | Transform or filter |

```pkl
let some: int? = 3
let none: int? = none
println(str(some.unwrapOr(0)))
println(str(none.unwrapOr(0)))
println(str(some.map((x: int) => x + 1).unwrapOr(0)))
```

Output:

```text
3
0
4
```

Do not compare an option to `none` with `==`. The checker rejects it and names the supported forms. Use `isNone()`, `if (let none = x)`, or `if (let some(v) = x)`.

## Unions

A union type accepts one of several types:

```pkl
fn describe(value: int | string) -> string {
    if (value is int) {
        "int:" + str(value as int)
    } else {
        "string:" + (value as string)
    }
}
```

Unions are erased at runtime; a union value is stored as one of the member types. Narrow with `is` and then cast with `as`, or use `as?`. Do not use `match` with type patterns to narrow a union and then cast inside the arm; the current compiler can fail at runtime. See [Unions](unions.md).

## Function types

A function type is written `fn (A, B) -> R`:

```pkl
fn apply(f: fn (int) -> int, x: int) -> int {
    f(x)
}

fn main() {
    println(str(apply((x: int) => x + 1, 4)))
}
```

Output:

```text
5
```

A function that returns nothing uses no arrow or `-> ()`. A lambda may omit parameter types when they can be inferred.

## Type aliases

`type` gives another name to a type:

```pkl
type Score = int
type Pair<T> = (T, T)

fn main() {
    let score: Score = 10
    let pair: Pair<int> = (1, 2)
    println(str(score + pair[0] + pair[1]))
}
```

Output:

```text
13
```

Aliases are transparent. They do not create a distinct type, so a `Score` is an `int`.

## `typeof` and `sizeof`

`typeof(x)` returns the runtime type name as a `string`. `sizeof(T)` returns the size in bytes.

```pkl
let score: Score = 10
println(typeof(score))
println(str(sizeof(int)))
println(str(sizeof(byte)))
```

Output:

```text
int
8
1
```

`sizeof` accepts a type, not an expression.

## Value and reference types

Primitives and tuples are values. Classes are references: assigning a class variable copies the reference, so both names see the same object. Structs are intended to be value types, but the current compiler aliases them; see [Structs](structs.md).

## Next

[Variables](variables.md) covers binding, mutation, and scope.
