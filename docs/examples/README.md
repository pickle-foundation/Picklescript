# Examples

Each example is a complete program. The `modules` example has two files. Run a single-file example with:

```text
pklc run examples/hello.pkl
```

All examples were compiled and run with the Windows x64 compiler for version `0.3.2`. Output shown below is the output of that run. Programs that read or write files use paths relative to the working directory.

| Example | Shows |
| --- | --- |
| [hello.pkl](hello.pkl) | A minimal `main` and `println` |
| [fizzbuzz.pkl](fizzbuzz.pkl) | Loops, `if` as an expression, integer remainder, early return |
| [shapes.pkl](shapes.pkl) | Enums with payloads and `match` |
| [word-frequency.pkl](word-frequency.pkl) | Maps, string splitting, sorting keys |
| [json-report.pkl](json-report.pkl) | `std.json` construction, serialization, parsing, and inspection |
| [base64.pkl](base64.pkl) | `std.encoding.base64` string helpers |
| [tasks.pkl](tasks.pkl) | `spawn`, `Task.join`, and `AtomicInt` |
| [errors.pkl](errors.pkl) | `throw`, `try`, `catch`, and `finally` |
| [files.pkl](files.pkl) | `write_file`, `read_file`, `delete`, and `splitLines` |
| [generics.pkl](generics.pkl) | Generic functions and a generic type alias |
| [classes.pkl](classes.pkl) | Abstract classes, interfaces, inheritance, statics, and properties |
| [modules/main.pkl](modules/main.pkl) | A two-file program with a named import |

## hello.pkl

```pkl
fn main() {
    println("hello, pickle")
}
```

```text
hello, pickle
```

## fizzbuzz.pkl

```pkl
fn label(n: int) -> string {
    if (n % 15 == 0) {
        return "FizzBuzz"
    }
    if (n % 3 == 0) {
        return "Fizz"
    }
    if (n % 5 == 0) {
        return "Buzz"
    }
    str(n)
}

fn main() {
    for (n in 1..=15) {
        println(label(n))
    }
}
```

```text
1
2
Fizz
4
Buzz
Fizz
7
8
Fizz
Buzz
11
Fizz
13
14
FizzBuzz
```

The final expression of `label` is its return value. The `return` statements exit early.

## shapes.pkl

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
    let shapes = [Shape.Circle(3), Shape.Rect(3, 4)]
    for (s in shapes) {
        println("area: " + str(area(s)))
    }
}
```

```text
area: 27
area: 12
```

`match` over an enum must cover every variant. A missing variant aborts at runtime with `fatal: pickle: match is not exhaustive`.

## word-frequency.pkl

```pkl
fn main() {
    let text = "the quick brown fox jumps over the lazy dog the fox"
    var counts = Map<string, int>()
    for (word in text.splitWhitespace()) {
        counts[word] = counts.getOr(word, 0) + 1
    }
    let keys = counts.keys().sorted()
    for (key in keys) {
        println(key + ": " + str(counts[key]))
    }
}
```

```text
brown: 1
dog: 1
fox: 2
jumps: 1
lazy: 1
over: 1
quick: 1
the: 3
```

`Map<string, int>()` constructs an empty map. Reading a missing key returns the zero value of the value type; assignment inserts. This example uses `getOr` for the read and assignment for the write. Iteration order is not insertion order, so the keys are sorted before printing.

## json-report.pkl

```pkl
import { Json, parse, stringify, asStr, asBool, asNum, field } from std.json

fn main() {
    let fields = {"name": Json.JStr("ada"), "scores": Json.JArr([Json.JNum(3.0), Json.JNum(5.0), Json.JNum(8.0)]), "active": Json.JBool(true)}
    let doc = Json.JObj(fields)
    let text = stringify(doc)
    println(text)

    let round = parse(text).unwrap()
    println(asStr(field(round, "name").unwrapOr(Json.JNull)).unwrapOr("?"))
    println(str(asBool(field(round, "active").unwrapOr(Json.JNull)).unwrapOr(false)))

    var total = 0.0
    match (field(round, "scores")) {
        case some(Json.JArr(items)) -> {
            for (item in items) {
                total = total + asNum(item).unwrapOr(0.0)
            }
        }
        case _ -> {}
    }
    println(str(total))
}
```

```text
{"scores":[3,5,8],"name":"ada","active":true}
ada
true
16
```

Object key order in `stringify` follows map iteration order, which is not insertion order. Do not depend on the exact serialized key order. Enum variants of an imported enum are referenced through the enum name, as in `Json.JStr`.

## base64.pkl

```pkl
import { encodeString, decodeString } from std.encoding.base64

fn main() {
    let original = "pickle"
    let encoded = encodeString(original)
    println(encoded)
    println(decodeString(encoded).unwrapOr("?"))
}
```

```text
cGlja2xl
pickle
```

`encodeString` and `decodeString` operate on UTF-8 text. The byte-oriented functions are `encode` and `decode`. `decodeString` returns `none` on invalid input.

## tasks.pkl

```pkl
import { spawn, AtomicInt } from std.thread

fn main() {
    let counter = AtomicInt(0)
    let a = spawn(fn () {
        let _ = counter.add(1)
    })
    let b = spawn(fn () {
        let _ = counter.add(1)
    })
    a.join()
    b.join()
    println(str(counter.load()))
}
```

```text
2
```

`spawn` starts a task and returns a `Task`. `join` waits for it. The two increments are atomic, so the final value is always `2`. Without `AtomicInt`, the result would depend on scheduling.

## errors.pkl

```pkl
fn divide(a: int, b: int) -> int {
    if (b == 0) {
        throw "division by zero"
    }
    a / b
}

fn main() {
    try {
        println(str(divide(10, 2)))
        println(str(divide(1, 0)))
    } catch (e) {
        println("caught: " + e)
    } finally {
        println("done")
    }
}
```

```text
5
caught: division by zero
done
```

Exception payloads are strings. The `catch` binding is the thrown string. `finally` runs after the `catch` block, including when the block returns or leaves the enclosing loop.

## files.pkl

```pkl
fn main() {
    let path = "example-temp.txt"
    if (write_file(path, "line one\nline two\n")) {
        let text = read_file(path).unwrapOr("")
        let lines = text.splitLines()
        println(str(len(lines)))
        println(lines[0])
        println(str(delete(path)))
    }
}
```

```text
2
line one
true
```

`write_file` returns `false` on failure and does not create parent directories. `read_file` returns `none` when the file cannot be read. `splitLines` removes the trailing newline and returns one entry per line. The program removes the file it created.

## generics.pkl

```pkl
fn first<T>(xs: List<T>) -> T? {
    if (len(xs) == 0) {
        return none
    }
    xs[0]
}

type Pair<T> = (T, T)

fn main() {
    let a = first([10, 20])
    let b = first(["x", "y"])
    println(str(a.unwrapOr(0)) + " " + b.unwrapOr("?"))
    let p: Pair<int> = (3, 4)
    println(str(p[0] + p[1]))
}
```

```text
10 x
7
```

Generic functions and generic type aliases are supported. Generic classes and generic structs are not usable in the current compiler. See [Generics](../language/generics.md).

## classes.pkl

```pkl
interface Describable {
    fn describe() -> string
}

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

class Dog extends Animal implements Describable {
    static var created: int = 0
    var tricks: int

    constructor(name: string, tricks: int) {
        super(name)
        this.tricks = tricks
        Dog.created = Dog.created + 1
    }

    override fn sound() -> string {
        "woof"
    }

    fn describe() -> string {
        "dog with " + str(this.tricks) + " tricks"
    }

    property skill: int {
        get { this.tricks }
        set { this.tricks = value }
    }
}

fn main() {
    let d = Dog("rex", 2)
    println(d.speak())
    println(d.describe())
    d.skill = 5
    println(str(d.skill))
    println(str(Dog.created))
    let base: Animal = d
    println(base.sound())
}
```

```text
rex says woof
dog with 2 tricks
5
1
woof
```

`override` is required on `Dog.sound`. A call through the `Animal` type dispatches to the subclass implementation. A property setter writes through `value`.

## modules

`modules/geometry.pkl`:

```pkl
module geometry

fn area(width: int, height: int) -> int {
    width * height
}

fn perimeter(width: int, height: int) -> int {
    2 * (width + height)
}
```

`modules/main.pkl`:

```pkl
module main

import { area, perimeter } from geometry

fn main() {
    println("area: " + str(area(3, 4)))
    println("perimeter: " + str(perimeter(3, 4)))
}
```

Run from the `examples/modules` directory:

```text
pklc run main.pkl
```

```text
area: 12
perimeter: 14
```

An import path is resolved relative to the importing file. The module name in the file must match the path used to reach it. See [Modules](../language/modules.md).

## Next

- [Language overview](../language/README.md)
- [Standard library](../stdlib/README.md)
- [Builtins](../reference/builtins.md)
