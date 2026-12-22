# Interfaces

An interface declares a method and property contract. Classes and structs implement interfaces and dispatch through interface-typed values at runtime.

## Declaration

```pkl
interface Named {
    fn name() -> string
}

interface Sized {
    property size: int
}
```

Methods have signatures but no body. A property declares its type; the implementer supplies the getter and optional setter.

## Implementing

```pkl
class Item implements Named, Sized {
    var label: string
    var count: int

    constructor(label: string, count: int) {
        this.label = label
        this.count = count
    }

    fn name() -> string {
        this.label
    }

    property size: int {
        get { this.count }
        set { this.count = value }
    }
}
```

An implementing type must define every method and property in the interface. Multiple interfaces are separated by commas. A struct may implement interfaces too.

## Dynamic dispatch

An interface-typed value calls the concrete implementation:

```pkl
let item = Item("box", 2)
let named: Named = item
let sized: Sized = item
println(named.name())
sized.size = 5
println(str(sized.size))
```

Output:

```text
box
5
```

Method calls are virtual; field access is not available through an interface type.

## Generic interfaces

An interface may declare type parameters, and an implementation may bind them:

```pkl
interface Box<T> {
    fn get() -> T
}

class IntBox implements Box<int> {
    var value: int

    constructor(value: int) {
        this.value = value
    }

    fn get() -> int {
        this.value
    }
}

fn main() {
    let boxed: Box<int> = IntBox(4)
    println(str(boxed.get()))
}
```

Output:

```text
4
```

## Limitations

- Interface inheritance is parsed but not lowered. `interface B extends A` produces `codegen: B has no method ...` when an inherited method is called through `B`.
- Default method bodies are not supported. The parser accepts a body, but the implementing class must still define the method, and calls through the interface fail.
- Interface constants cannot be read through the interface type. `Counted.KIND` is an unknown member.
- `is` works against an interface type, and `as?` narrows an interface value to a concrete class.

## Next

[Unions](unions.md) covers inline sum types.
