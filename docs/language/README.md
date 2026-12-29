# Language overview

PickleScript is statically typed and expression-oriented. Every value has a type known at compile time. Functions, methods, and blocks return the value of their last expression unless an explicit `return` is used.

This page indexes the language pages. Each linked page states the implemented rules and the current limitations.

## A small program

```pkl
enum Shape {
    Circle(radius: int)
    Rect(width: int, height: int)
}

fn area(s: Shape) -> int {
    match (s) {
        case Shape.Circle(r) -> 3 * r * r
        case Shape.Rect(w, h) -> w * h
    }
}

fn main() {
    let shapes = [Shape.Circle(2), Shape.Rect(3, 4)]
    for (s in shapes) {
        println("area: " + str(area(s)))
    }
}
```

Output:

```text
area: 12
area: 12
```

## Topics

| Topic | Page |
| --- | --- |
| Files, comments, literals, operators, and statements | [Syntax](syntax.md) |
| Primitive types, collections, options, unions, and function types | [Types](types.md) |
| `let`, `var`, `const`, destructuring, and scope | [Variables](variables.md) |
| Functions, defaults, lambdas, closures, and generics | [Functions](functions.md) |
| `if`, `while`, `for`, `match`, and `if let` | [Control flow](control-flow.md) |
| Classes, inheritance, properties, and constructors | [Classes](classes.md) |
| Structs and positional construction | [Structs](structs.md) |
| Enums and payload variants | [Enums](enums.md) |
| Interfaces and dynamic dispatch | [Interfaces](interfaces.md) |
| Inline union types | [Unions](unions.md) |
| Generic functions, classes, and aliases | [Generics](generics.md) |
| `throw`, `try`, `catch`, and `finally` | [Exceptions](exceptions.md) |
| Module declarations and imports | [Modules](modules.md) |
| `List`, `Map`, tuples, and ranges | [Collections](collections.md) |
| UTF-8 strings and text methods | [Strings](strings.md) |
| `async`/`await`, tasks, and synchronization | [Concurrency](concurrency.md) |
| Test suites and assertions | [Testing](testing.md) |
| Raw memory and pointers | [Unsafe code](unsafe.md) |
| `#[manualAlloc]`, moves, and explicit release | [Ownership](ownership.md) |
| Native libraries, `#[export]`, and `#[extern]` | [Interop](interop.md) |
| `#[deprecated]` and `--deny-deprecated` | [Deprecations](deprecations.md) |
| Known gaps and workarounds | [Limitations](limitations.md) |

## Design in one page

- **Static types.** The checker rejects a call with the wrong argument count or type. There is no implicit conversion between `int` and `float` in a typed position; use an explicit cast.
- **Value and reference types.** Primitives are values. Classes are references. Structs currently behave as references too; see [Structs](structs.md).
- **Null safety.** A value that can be absent has type `T?`. You must unwrap it with `if (let some(v) = x)`, `?`, `unwrapOr`, or `??`.
- **Expression tails.** A block returns its final expression. `if` and `match` can produce values.
- **No exceptions for control flow.** `throw` carries a string payload. Use `T?` for expected absence and exceptions for failures.
- **Explicit imports.** Every module is imported by path. There are no implicit user-module imports.

## Naming

| Kind | Convention | Example |
| --- | --- | --- |
| Functions and methods | `camelCase` | `readFile`, `toString` |
| Classes, structs, enums, interfaces | `PascalCase` | `HttpClient`, `Json` |
| Variables and parameters | `camelCase` | `userName` |
| Constants | `UPPER_SNAKE` | `MAX_READ` |
| Modules | `lowercase` or `lower_snake` | `std.net.http` |

The compiler does not enforce these conventions. They match the standard library and the examples.

## Next

Start with [Syntax](syntax.md). [Limitations](limitations.md) lists the known gaps.
