# Functions

Function declarations use `fn`, a name, a parameter list, an optional return type, and a body.

```pkl
fn add(a: int, b: int) -> int {
    a + b
}

fn main() {
    println(str(add(2, 3)))
}
```

Output:

```text
5
```

The body is a block. Its last expression is the return value, so `a + b` needs no `return`. An explicit `return` also works and is useful for an early exit.

```pkl
fn sign(n: int) -> int {
    if (n < 0) {
        return -1
    }
    if (n > 0) {
        return 1
    }
    0
}
```

## Return types

The return type follows `->`. Omit it when the function returns nothing:

```pkl
fn greet(name: string) {
    println("hello, " + name)
}
```

`-> ()` is also accepted and means the same as omitting the return type. A function that returns a value must return on every path. The checker reports a missing return when a branch falls through without a value. A unit function may use a bare `return` or return the result of another unit call.

## Parameters

Parameters are `name: type` pairs separated by commas. A parameter may have a default:

```pkl
fn greet(name: string, greeting: string = "hello") -> string {
    greeting + ", " + name
}

fn main() {
    println(greet("ada"))
    println(greet("ada", "hi"))
}
```

Output:

```text
hello, ada
hi, ada
```

Defaults must come after required parameters. A default is evaluated at the call site. A function value created from a lambda, or from a named top-level function, keeps its parameter names and defaults; a value typed only as a plain `fn (...)` type keeps the types and callers must pass every argument.

## Named arguments

An argument may be written `name: value` to match a parameter by name. Named arguments come after the positional ones, and their order does not matter. A named call may skip any parameter that has a default:

```pkl
fn connect(host: string, port: int = 80, tls: bool = false) -> string {
    var out = host + ":" + str(port)
    if (tls) {
        out = out + " (tls)"
    }
    out
}

fn main() {
    println(connect("example.com"))
    println(connect("example.com", tls: true))
    println(connect(tls: true, host: "example.com", port: 8443))
}
```

Output:

```text
example.com:80
example.com:80 (tls)
example.com:8443 (tls)
```

The same rules apply to methods, static methods, class constructors and generic calls:

```pkl
class Point {
    var x: int
    var y: int

    constructor(x: int, y: int = 0) {
        this.x = x
        this.y = y
    }

    fn shifted(dx: int, dy: int = 0) -> int {
        this.x + dx + this.y + dy
    }

    static fn sum(a: int, b: int) -> int {
        a + b
    }
}

fn main() {
    let p = Point(y: 2, x: 1)
    println(str(p.shifted(dy: 5, dx: 3)))
    println(str(Point.sum(b: 4, a: 3)))
}
```

Output:

```text
11
7
```

A positional argument cannot follow a named one, a name cannot be repeated, and an unknown name is an error that lists the parameters. A call cannot combine named arguments with a spread.

Named arguments work on user-defined declarations, builtins, and function values whose origin is known (a lambda or a named declaration). An enum variant still takes positional arguments only; a named argument there is rejected with E0410.

## Rest parameters

A final parameter written `...name: T` collects every extra argument into a `List<T>` bound to `name`:

```pkl
fn total(label: string, ...values: int) -> int {
    var sum = 0
    for (v in values) {
        sum = sum + v
    }
    sum
}

fn main() {
    println(str(total("a", 1, 2, 3)))
    let xs = [4, 5]
    println(str(total("b", ...xs)))
}
```

Output:

```text
6
9
```

The declared type is the element type. The rest parameter must be last, may appear once, and needs an explicit element type; it cannot have a default. Named arguments fill the fixed parameters before it, and positional extras collect into the list. Rest parameters are not allowed in lambdas, `#[export]` functions, or `#[extern]` declarations.

## Recursion and order

Functions may call themselves and may call another function declared later in the same module:

```pkl
fn factorial(n: int) -> int {
    if (n <= 1) {
        return 1
    }
    n * factorial(n - 1)
}

fn main() {
    println(str(factorial(5)))
}
```

Output:

```text
120
```

Nested named functions are not supported. Declare helpers at module level. A local lambda is the alternative when a helper needs the local scope.

## Lambdas

A lambda is an anonymous function. The expression form uses `=>`:

```pkl
let double = (x: int) => x * 2
let add = (x: int, y: int) => x + y
println(str(double(4)))
println(str(add(2, 3)))
```

Output:

```text
8
5
```

A lambda with no parameters uses empty parentheses:

```pkl
let answer = () => 42
```

The block form uses `fn` and braces:

```pkl
let block = fn (x: int) -> int {
    let y = x * 2
    y + 1
}
println(str(block(4)))
```

Output:

```text
9
```

The parameter types can be omitted when the expected function type supplies them, as in `list.map((x) => x + 1)`.

## Function values

A function name used without parentheses is a value. Its type is `fn (A, B) -> R`:

```pkl
fn apply(f: fn (int) -> int, x: int) -> int {
    f(x)
}

fn double(n: int) -> int {
    n * 2
}

fn main() {
    println(str(apply(double, 4)))
    let f = double
    println(str(f(5)))
}
```

Output:

```text
8
10
```

A function value and a top-level function may share a name. The nearest binding wins: inside a block that declares a function-typed local `f`, a call `f(...)` calls the local even when the module also declares `fn f(...)`. Only a call to a name bound to a function value takes over the module function this way; a local of another type does not hide a function at a call site.

## Closures

A lambda may read a local from the enclosing function. The value is captured by value at the point the lambda is created:

```pkl
fn makeReader() -> fn () -> int {
    let n = 7
    fn () => n
}

fn main() {
    let read = makeReader()
    println(str(read()))
}
```

Output:

```text
7
```

Closure mutation is a permanent limitation: assigning to a captured local inside the lambda is rejected by codegen because captures are copied by value. To mutate shared state, capture an object and change its field:

```pkl
class Box {
    var n: int
    constructor(n: int) {
        this.n = n
    }
}

fn main() {
    let box = Box(0)
    let inc = fn () {
        box.n = box.n + 1
    }
    inc()
    inc()
    println(str(box.n))
}
```

Output:

```text
2
```

The object reference is captured by value, so both the lambda and the caller see the same object.

Inside a method, `this` is an enclosing binding too, and a lambda captures it the same way. A lambda can call a method on `this` or read a field through it:

```pkl
class Counter {
    var n: int = 0

    fn bump() {
        this.n = this.n + 1
    }

    fn stepper() -> fn () -> void {
        fn () {
            this.bump()
        }
    }
}

fn main() {
    let counter = Counter()
    let step = counter.stepper()
    step()
    step()
    println(str(counter.n))
}
```

Output:

```text
2
```

Assigning to `this` itself inside a lambda is still rejected; mutate through a field instead.

## Callable objects

A class or struct with an instance method named `handle` converts to a function type with `as` when the method's parameters and return type match. The cast binds the receiver, so the value carries the object the way a method value does:

```pkl
type Handler = fn (string) -> string

class Greeter {
    var prefix: string

    constructor(prefix: string) {
        this.prefix = prefix
    }

    fn handle(request: string) -> string {
        this.prefix + ":" + request
    }
}

fn main() {
    let handler = Greeter("hi") as Handler
    println(handler("x"))
    let handlers: List<Handler> = [Greeter("a") as Handler, fn (request: string) -> string {
        "plain:" + request
    }]
    for (h in handlers) {
        println(h("y"))
    }
}
```

Output:

```text
hi:x
a:y
plain:y
```

The conversion is explicit. Assigning the object directly, `let handler: Handler = Greeter("hi")`, is a type mismatch, and the diagnostic points at `as`. A class whose `handle` signature does not match the target function type is still rejected. A method value, `greeter.handle`, is the other way to carry a receiver and needs no cast.

## Generic functions

A function can declare type parameters after its name:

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

fn main() {
    println(str(id(7)))
    println(id("hi"))
    println(str(first([1, 2, 3]).unwrapOr(0)))
}
```

Output:

```text
7
hi
1
```

Type arguments are inferred from the call. They can also be written explicitly: `id<int>(7)`.

Generic classes and structs are not fully lowered by the current compiler. Generic functions and generic type aliases work. See [Generics](generics.md).

## `main`

The entry point is `fn main()`. It takes no parameters and returns nothing. Program arguments are read with `args()`, and the process exit status is set with `exit(n)`.

```pkl
fn main() {
    let argv = args()
    if (len(argv) == 0) {
        println("usage: greet <name>")
        exit(1)
    }
    println("hello, " + argv[0])
}
```

## Next

[Control flow](control-flow.md) covers the statements that can appear inside a function.
