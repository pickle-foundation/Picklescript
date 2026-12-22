# Unions

An inline union type accepts a value of one of several types. Unions are erased at runtime; the value is stored as one of the member types and must be narrowed before use.

## Syntax

```pkl
fn describe(value: int | string) -> string {
    if (value is int) {
        return "int:" + str(value as int)
    }
    "string:" + (value as string)
}
```

A union is written with `|` between types. It may appear in a parameter, return type, field, local annotation, or collection element type. Unions cannot be named directly, but a type alias can name one:

```pkl
type IntOrText = int | string
```

## Narrowing

The supported narrowing forms are `is`, `as`, and `as?`.

```pkl
let x: int | string = 3
let n = x as? int
println(str(n.unwrapOr(0)))
println(str((x as? string).isNone()))
```

Output:

```text
3
true
```

`is` tests the runtime member type. `as` is unchecked and aborts if the value is the wrong member. `as?` returns an option and is the safer choice when the member is not known.

Class unions work the same way:

```pkl
class Dog {
    fn speak() -> string { "woof" }
}

class Cat {
    fn speak() -> string { "meow" }
}

fn describe(a: Dog | Cat) -> string {
    if (a is Dog) {
        return (a as Dog).speak()
    }
    (a as Cat).speak()
}
```

## `match` caveat

`match` does not narrow a union by type. An arm that names a type, such as `case Dog ->`, is rejected at check time with E0364 because it would otherwise bind every value instead of testing the type. Use an `if` chain with `is` and `as`, or `as?`, instead. See [Limitations](limitations.md).

## Semantics

- A union does not allocate a wrapper. The value keeps its original representation.
- A union value must be narrowed before calling members that are not common to every member.
- Unions do not support `==` between different member types; narrow first.
- `T | none` is not the same as `T?`. Use `T?` for optional values.
- A union with a single member is that type.

## Next

[Generics](generics.md) covers parameterized functions and types.
