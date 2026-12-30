# Structs

A struct groups named fields. The language intends structs to be value types, but the current compiler aliases them. Treat this page as the behavior of the implementation, not the intended design.

## Declaration

```pkl
struct Point {
    var x: int
    var y: int

    fn sum() -> int {
        this.x + this.y
    }
}
```

A struct is constructed positionally, with one argument per field in declaration order:

```pkl
let p = Point(3, 4)
println(str(p.sum()))
```

Output:

```text
7
```

Fields with initializers do not add constructor parameters:

```pkl
struct Defaulted {
    var a: int = 1
    var b: int = 2
}

let d = Defaulted()
```

## Constructors

An explicit `constructor` or `init` block is not usable. A struct that declares one is rejected at check time with `structs do not support constructors` or ``structs do not support `init` blocks``. Use the implicit positional constructor and a static factory for setup logic.

## Methods and properties

Instance methods, static methods, and properties work the same way as on classes:

```pkl
struct Vec {
    var x: int
    var y: int

    static fn zero() -> Vec {
        Vec(0, 0)
    }

    property label: string {
        get { str(this.x) + "," + str(this.y) }
    }
}

fn main() {
    println(Vec.zero().label)
}
```

Output:

```text
0,0
```

A struct can implement interfaces and dispatch through an interface value. It cannot extend a class or another struct.

## Aliasing

Assignment, parameter passing, and list indexing copy the struct reference, not the fields. Mutation through any alias is visible through all of them.

```pkl
struct Point {
    var x: int
    var y: int
}

fn bump(p: Point) {
    p.x = p.x + 1
}

fn main() {
    let a = Point(1, 2)
    let b = a
    b.x = 9
    println(str(a.x) + " " + str(b.x))
    bump(a)
    println(str(a.x))
    let xs = [Point(5, 6)]
    let c = xs[0]
    c.y = 7
    println(str(xs[0].y))
}
```

Output:

```text
9 9
10
7
```

This contradicts the value semantics described by older language notes. Do not rely on copying a struct to isolate state.

## Equality

`==` compares structs structurally: same struct type and field-wise equality with the same value rules as nested fields. Two separately constructed structs with equal fields compare equal.

```pkl
let a = Point(3, 4)
let b = Point(3, 4)
println(str(a == b))
```

Output:

```text
true
```

Struct fields follow value semantics for equality; a class or interface field still compares by identity. Map keys use the same contract, so equal struct values address the same entry. Assignment and parameter passing still alias the struct object until the copy model lands (see [Limitations](limitations.md)).

## Destructuring

A struct can be unpacked by field name:

```pkl
let {x, y} = Point(3, 4)
println(str(x + y))
```

Output:

```text
7
```

The binding order follows the pattern, not the declaration order.

## Generics

A generic struct parses, but its fields keep the type parameter at use sites. `Pair<T>` cannot be assigned to a concrete field type without a cast, and `Pair(1, 2)` fails when the field type is read as `T`. Use a concrete struct or a tuple.

## Next

[Enums](enums.md) covers tagged variants with payloads.
