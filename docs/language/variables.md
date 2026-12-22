# Variables

`let`, `var`, and `const` introduce bindings with different reassignment rules.

## `let`

```pkl
let name = "pickle"
let count: int = 3
```

`let` bindings cannot be reassigned. The type is inferred from the initializer unless you write an annotation. A `let` must have an initializer.

## `var`

```pkl
var count = 0
count = count + 1
count += 2
```

A `var` can be reassigned and supports compound assignment. It also needs an initializer unless it is a class field.

## `const`

```pkl
const LIMIT: int = 3
const NAME: string = "pickle"
```

A `const` is a fixed value. It is available at module level and inside a function. It cannot be reassigned. A local `const` is still scoped to its block.

## Type annotations

An annotation follows a colon:

```pkl
let count: int = 3
let names: List<string> = ["ada", "grace"]
let lookup: Map<string, int> = {"a": 1}
let maybe: int? = none
```

Annotations are optional when the initializer gives the compiler enough information. An annotation is useful at a boundary or when the initializer is a collection literal whose element type would otherwise be ambiguous.

## Globals

A top-level `var` or `const` is a module global. Functions in the same module can read and write it.

```pkl
var counter: int = 0

fn bump() {
    counter = counter + 1
}

fn main() {
    bump()
    bump()
    println(str(counter))
}
```

Output:

```text
2
```

Globals are initialized before `main` runs. Do not rely on one global's initializer reading another global that has not been initialized yet.

A module-level `const` or top-level `var` can omit its type annotation. The type comes from the initializer, including arithmetic, string concatenation, enum variants, constructor calls, and references to other constants, so `const SUM = 2 + 1` and `const TOTAL = SUM + 1` are valid. One limit remains for a scalar top-level `var`: the value is written into the image before `main`, so its initializer must be a literal.

```pkl
const BASE = 4
const SCALE = BASE + 1
const NAME = "pickle"

fn main() {
    println(NAME + str(SCALE))
}
```

Output:

```text
pickle5
```

## Scope and shadowing

A block creates a scope. A name declared in an inner block is not visible outside it, and it may shadow an outer name.

```pkl
fn main() {
    let a = 1
    {
        let a = 100
        println(str(a))
    }
    println(str(a))
}
```

Output:

```text
100
1
```

The compiler does not warn about shadowing.

## Destructuring

A tuple or struct can be unpacked at the declaration:

```pkl
struct Point {
    var x: int
    var y: int
}

fn main() {
    let (left, right) = (1, 2)
    let {x, y} = Point(3, 4)
    println(str(left + right + x + y))
}
```

Output:

```text
10
```

List destructuring is not supported. `let [a, b] = ...` is a parse error.

Use `_` to discard a value:

```pkl
let _ = 42
```

`_` is a binding like any other, but the compiler does not warn when it is unused.

## Uninitialized locals

A local may be declared without an initializer, but it must be assigned on every path before it is read. The checker tracks definite assignment and reports E0356 otherwise, so a read can never see an uninitialized slot.

```pkl
fn pick(flag: bool) -> int {
    var x: int
    if (flag) {
        x = 1
    } else {
        x = 2
    }
    x
}
```

An assignment inside a loop body is not definite, because the loop may run zero times. A `match` proves an assignment only when an arm without a guard matches every value.

```pkl
var x: int
while (ready()) {
    x = 1
}
print(str(x)) // error: use of `x` before it is assigned
```

Class fields and globals are initialized differently. A field without an initializer is set by the constructor. A top-level `var` must have an initializer; `var g: int` at module level is a parse error.

## `init` blocks

A class can run setup code when an instance is created:

```pkl
class Counter {
    var n: int

    init {
        this.n = 10
    }

    fn bump() {
        this.n = this.n + 1
    }
}

fn main() {
    let c = Counter(0)
    c.bump()
    println(str(c.n))
}
```

Output:

```text
11
```

The implicit constructor takes one argument per field that has no initializer, so `Counter(0)` supplies `n`. The `init` block then overwrites it with 10. If every field has a default value, the constructor takes no arguments. There is no module-level `init` block. See [Classes](classes.md) for explicit constructors.

## Next

[Functions](functions.md) covers parameters, return values, and closures.
