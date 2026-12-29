# Control flow

PickleScript has `if`, `while`, `for`, `match`, and `if let`. Conditions are `bool` expressions; there is no truthiness conversion from integers or references. Braces are mandatory.

## `if`

`if` takes a `bool` and a block. `else if` and `else` chain as expected.

```pkl
let n = 3
if (n < 0) {
    println("neg")
} else if (n == 0) {
    println("zero")
} else {
    println("pos")
}
```

`if` is an expression. Both branches must produce a compatible type when the result is used.

```pkl
let label = if (n > 0) { "pos" } else { "nonpos" }
let value = if (n > 0) { 1 } else { 0 }
```

An `if` without `else` produces unit and is only useful as a statement.

## `while`

```pkl
var i = 0
while (i < 3) {
    println(str(i))
    i += 1
}
```

There is no `do while` and no `loop` keyword. Use `while (true)` with an explicit `break` for an unbounded loop.

## `for`

`for (name in iterable) { ... }` iterates a range, a list, a string, a map, or a user type implementing `Iterable<T>` and `Iterator<T>`.

```pkl
for (n in 0..3) {
    println(str(n))
}
for (n in 1..=3) {
    println(str(n))
}
for (x in [10, 20]) {
    println(str(x))
}
```

`0..3` excludes 3. `1..=3` includes it.

A string iterates its UTF-8 bytes as `byte` values:

```pkl
for (b in "AB") {
    println(str(b as int))
}
```

Output:

```text
65
66
```

A map iterates `(key, value)` tuples. Iteration order is unspecified and depends on the hash table layout. Do not use map iteration order as program logic.

```pkl
let counts = {"a": 1, "b": 2}
for ((key, value) in counts) {
    println(key + str(value))
}
```

C-style `for` is also supported. The initializer may declare a variable, and the step is an assignment expression:

```pkl
for (var i = 0; i < 3; i += 1) {
    println(str(i))
}
```

`break` exits the innermost loop. `continue` skips to the next iteration. Both also work inside a `for` over a custom iterator.

### Custom iteration

A type is iterable when it implements `Iterable<T>` and returns an `Iterator<T>` from `iterator()`. The iterator returns `T?` from `next()` and signals the end with `none`.

```pkl
class Countdown implements Iterable<int>, Iterator<int> {
    var n: int

    constructor(n: int) {
        this.n = n
    }

    fn iterator() -> Iterator<int> {
        this
    }

    fn next() -> int? {
        if (this.n <= 0) {
            return none
        }
        let v = this.n
        this.n = this.n - 1
        return v
    }
}

fn main() {
    for (v in Countdown(4)) {
        println(str(v))
    }
}
```

Output:

```text
4
3
2
1
```

The iterator is consumed by the loop; iterating the same object twice requires a fresh iterator.

## `match`

`match (value)` dispatches on literals, enum variants, tuple patterns, option variants, or a binding pattern. Guards use `if`.

```pkl
fn classify(n: int) -> string {
    match (n) {
        case 0 -> "zero"
        case 1 | 2 | 3 -> "small"
        case v if v < 0 -> "negative"
        case _ -> "large"
    }
}
```

Arms are expressions. The result type is the common type of all arms. A trailing comma is not required.

Patterns supported by the current compiler:

| Pattern | Example |
| --- | --- |
| Literal | `case 0`, `case "a"`, `case true` |
| Or | `case 1 \| 2 \| 3` |
| Binding | `case v` |
| Guard | `case v if v > 0` |
| Wildcard | `case _` |
| Tuple | `case (a, b)` |
| Enum variant with payload | `case Mood.Busy(level)` |
| Option | `case some(v)`, `case none` |
| Int range | `case 0..=3`, `case 4..9`, `case -5..=-1` |

An inclusive range pattern matches both bounds (`0..=3` matches 0 through 3);
an exclusive range pattern matches the lower bound and stops before the upper
bound (`4..9` matches 4 through 8). Range bounds are integer literals, and the
scrutinee must be an `int`.

Exhaustiveness is checked at runtime, not compile time. A `match` that reaches the end without a matching arm aborts with `fatal: pickle: match is not exhaustive` and a nonzero exit. Always include a `_` arm unless the scrutinee is an enum with every variant covered.

`match` can also be used as a statement. Each arm then has unit type.

An arm body is normally an expression. A bare `return`, `break`, or `continue` is also accepted and behaves exactly like the braced form:

```pkl
fn firstEven(limit: int) -> int {
    var i = 0
    while (i < limit) {
        i = i + 1
        match (i % 2) {
            case 0 -> return i
            case _ -> continue
        }
    }
    -1
}
```

`case 0 -> return i` means `case 0 -> { return i }`, so it returns from `firstEven`, not from the match.

## `if let`

`if let` tests an option and binds the payload:

```pkl
let maybe: int? = 5
if (let some(v) = maybe) {
    println("some " + str(v))
} else {
    println("none")
}
if (let none = maybe) {
    println("none")
}
```

The `none` form has no binding. There is no `while let`.

## Next

[Classes](classes.md) covers the object model.
