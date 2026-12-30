# Enums

An enum is a closed set of variants. A variant may carry named payload fields. Enums are values and compare by variant and payload.

## Declaration

```pkl
enum Suit {
    Hearts
    Spades
    Clubs
    Diamonds
}

enum Mood {
    Calm
    Busy(level: int)
    Finished
}
```

Variants are separated by newlines, not commas. A payload variant declares fields as `name: type` pairs.

## Construction

A unit variant is referenced as `Suit.Hearts`. A payload variant is constructed as a call:

```pkl
let mood = Mood.Busy(3)
```

Payload fields are positional at construction. They are bound by position in `match`; they cannot be read by name from a value.

## Matching

`match` is the only way to inspect an enum payload:

```pkl
fn moodName(m: Mood) -> string {
    match (m) {
        case Mood.Calm -> "calm"
        case Mood.Busy(level) -> "busy(" + str(level) + ")"
        case Mood.Finished -> "finished"
    }
}
```

A variant with several fields binds them in order:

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
```

A missing arm is a runtime failure, not a compile-time error. Include every variant or a `_` arm.

## Equality and hashing

Enums compare structurally: same variant tag and field-wise equal payloads, with nested composites compared recursively and classes by identity.

```pkl
println(str(Suit.Hearts == Suit.Hearts))
println(str(Suit.Hearts == Suit.Spades))
```

Output:

```text
true
false
```

Enums can be used as map keys:

```pkl
let values = {Suit.Hearts: 1, Suit.Spades: 2}
println(str(values[Suit.Hearts]))
```

Output:

```text
1
```

## Explicit discriminants

A variant may carry an integer discriminant:

```pkl
enum Code {
    Ok = 200
    NotFound = 404
}
```

The discriminant is not readable through a cast. `Code.NotFound as int` is rejected with E0363. There is no public way to read the integer value.

## Limitations

- Enum methods are not supported. A method declaration inside an enum is a parse error.
- `str(enumValue)` is rejected. Use `match` to produce text.
- Payload fields cannot be accessed by name. `mood.level` is not a member.
- An enum cannot be cast to `int`.
- Enums cannot have generic parameters.

## Next

[Interfaces](interfaces.md) covers dynamic dispatch.
