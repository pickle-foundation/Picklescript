# Generics

Generics parameterize functions, interfaces, and type aliases. Generic classes and structs parse but are not fully lowered; generic functions are the usable form for most code.

## Generic functions

A type parameter is declared after the function name and used in the signature and body:

```pkl
fn id<T>(x: T) -> T {
    x
}

fn first<T>(xs: List<T>) -> T? {
    if (len(xs) == 0) {
        return none
    }
    xs[0]
}
```

Type arguments are inferred from the call:

```pkl
println(str(id(7)))
println(id("hi"))
let a = first([1, 2])
let b = first(["x"])
```

They can also be written explicitly:

```pkl
println(str(id<int>(7)))
println(str(first<int>([7]).unwrapOr(0)))
```

A call that cannot infer a type parameter is a compile error.

## Generic type aliases

```pkl
type Pair<T> = (T, T)

fn main() {
    let p: Pair<int> = (1, 2)
    println(str(p[0] + p[1]))
}
```

Output:

```text
3
```

An alias does not create a new type. `Pair<int>` is exactly `(int, int)`.

## Generic interfaces

Interfaces accept type parameters, and a concrete class can bind them:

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
```

An interface-typed value may use the bound type: `Box<int>`.

## Generic classes and structs

A generic class parses, but instantiation is not lowered:

```pkl
class Box<T> {
    var value: T
}

let b = Box<int>(3)
```

This fails with `codegen: Box is not lowered`. A generic struct keeps the type parameter `T` in field reads, so `let n: int = pair.first` reports that `T` does not satisfy `int`. Use a concrete class or struct, or a tuple.

## Generic methods

Methods cannot declare their own type parameters. A static or instance method with `<T>` fails with `unknown type T`. Put the generic logic in a free function and pass the receiver explicitly.

## Constraints

There are no trait bounds, `where` clauses, or specialization. A type parameter supports only operations the checker can prove for every type, such as passing it through or storing it in a collection.

## Next

[Exceptions](exceptions.md) covers `throw`, `try`, and `catch`.
