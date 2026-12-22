# Classes

Classes are reference types with single inheritance, interfaces, static members, and properties. Assignment copies the reference, and `==` compares identity.

## Declaration

```pkl
class Point {
    var x: int
    var y: int

    constructor(x: int, y: int) {
        this.x = x
        this.y = y
    }

    fn lengthSquared() -> int {
        this.x * this.x + this.y * this.y
    }
}

fn main() {
    let p = Point(3, 4)
    println(str(p.lengthSquared()))
}
```

Output:

```text
25
```

Fields are declared with `var` or `let` and a type. Methods are `fn` members. `this` is the receiver. Construction uses the class name as a call; there is no `new` keyword.

## Constructors

A primary constructor is `constructor(params) { ... }`. It must initialize the fields the class needs.

If a class declares no constructor, the compiler synthesizes one with a positional parameter for each field that has no initializer, in declaration order. Fields with initializers keep their defaults and add no parameter.

```pkl
class Config {
    var name: string = "default"
    var count: int = 5
}

class Pair {
    var left: int
    var right: int
}

fn main() {
    let c = Config()
    let p = Pair(1, 2)
    println(c.name + " " + str(c.count))
    println(str(p.left + p.right))
}
```

Output:

```text
default 5
3
```

### Named constructors

A named constructor is declared as `constructor.name(params)`. Its body must be a single `this(...)` delegation to the primary constructor:

```pkl
class Point {
    var x: int
    var y: int

    constructor(x: int, y: int) {
        this.x = x
        this.y = y
    }

    constructor.origin() {
        this(0, 0)
    }

    constructor.at(x: int) {
        this(x, x)
    }
}
```

Call them as `Point.origin()` and `Point.at(4)`. A named constructor body with other statements is rejected.

### `init` blocks

An `init` block runs after field initialization:

```pkl
class Counter {
    var n: int

    init {
        this.n = 10
    }
}
```

With an implicit constructor, `Counter(0)` supplies `n` and the block overwrites it. There is no module-level `init`.

### `deinit`

`deinit` is parsed as a class member but never runs. Do not use it for cleanup. See [Limitations](limitations.md).

## Inheritance

A class extends one class with `extends`. The subclass constructor calls the base constructor with `super(...)`.

```pkl
abstract class Animal {
    var name: string

    constructor(name: string) {
        this.name = name
    }

    abstract fn sound() -> string

    fn speak() -> string {
        this.name + " says " + this.sound()
    }
}

class Dog extends Animal {
    var tricks: int

    constructor(name: string, tricks: int) {
        super(name)
        this.tricks = tricks
    }

    override fn sound() -> string {
        "woof"
    }
}
```

`abstract class` cannot be instantiated. An `abstract fn` has no body and must be implemented by a concrete subclass.

A method that replaces an inherited method must be marked `override`. Omitting it is a compile error, not a silent replacement. `super.method()` calls the base implementation.

`final class` cannot be extended. `final` is also accepted on methods.

## Static members

`static var`, `static fn`, and `const` belong to the class rather than an instance:

```pkl
class Dog {
    static var created: int = 0
    const KIND: string = "dog"

    static fn make() -> Dog {
        Dog.created = Dog.created + 1
        Dog()
    }
}
```

Access them through the class name: `Dog.created`, `Dog.KIND`, `Dog.make()`. A static method has no `this` and cannot read instance fields.

## Properties

A property exposes a getter and setter. The setter receives the assigned value as `value`.

```pkl
class Leaf {
    var rawWeight: int

    constructor(rawWeight: int) {
        this.rawWeight = rawWeight
    }

    property weight: int {
        get { this.rawWeight }
        set { this.rawWeight = value }
    }
}

fn main() {
    let leaf = Leaf(5)
    leaf.weight = 8
    println(str(leaf.weight))
}
```

Output:

```text
8
```

A property may declare only a getter, which makes it read-only. Property access uses ordinary member syntax; there is no separate `get`/`set` call form.

## Visibility

`public`, `private`, and `protected` parse on members but are not enforced. Any caller can read or write any field. Treat visibility as documentation only until the checker implements it.

## Equality

`==` on two class values compares identity, not field contents:

```pkl
let a = Point(1, 2)
let b = Point(1, 2)
let c = a
println(str(a == b))
println(str(a == c))
```

Output:

```text
false
true
```

There is no synthesized structural equality. Implement a method when field-wise comparison is needed.

## Interfaces

A class implements one or more interfaces with `implements`:

```pkl
interface Describable {
    fn describe() -> string
}

class Leaf implements Describable {
    fn describe() -> string {
        "leaf"
    }
}
```

An interface-typed variable dispatches dynamically to the concrete implementation. See [Interfaces](interfaces.md).

## Generics

Generic classes parse but are not fully lowered. A class such as `Box<T>` fails at codegen when instantiated. Use a concrete class or a generic function. See [Generics](generics.md).

## Next

[Structs](structs.md) covers the value-type counterpart.
