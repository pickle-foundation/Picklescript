# Collections

PickleScript has `List<T>`, `Map<K, V>`, tuples, and ranges. Lists and maps are reference types (assignment copies the reference), while `==` and `!=` compare contents structurally. Classes and interfaces compare by identity.

## Lists

```pkl
var xs = [3, 1, 2]
xs.push(4)
println(str(len(xs)))
println(str(xs[0]))
```

A list literal infers `List<T>` from its elements. An empty literal needs an annotation: `let xs: List<int> = []`.

With an annotation, every element is checked against `T`, so several implementors of one interface, or several subclasses of one base class, can share a list:

```pkl
interface Node {
    fn render() -> string
}

class A implements Node {
    fn render() -> string {
        "a"
    }
}

class B implements Node {
    fn render() -> string {
        "b"
    }
}

fn main() {
    let nodes: List<Node> = [A(), B()]
    for (node in nodes) {
        println(node.render())
    }
}
```

Output:

```text
a
b
```

An unannotated literal takes its type from the first element, so mixing incompatible types there is an error.

Indexing is zero-based. A negative index or an index past the end crashes the process; there is no bounds exception. Index assignment replaces an existing element:

```pkl
xs[0] = 9
```

### List methods

| Signature | Behavior |
| --- | --- |
| `push(value: T)` | Append |
| `pop() -> T` | Remove and return the last element |
| `remove(index: int) -> T` | Remove and return the element at `index` |
| `insert(index: int, value: T)` | Insert before `index` |
| `sort()` | Sort in place, ascending |
| `reverse()` | Reverse in place |
| `clear()` | Remove every element |
| `len() -> int` | Element count |
| `isEmpty() -> bool` | True when empty |
| `contains(value: T) -> bool` | Membership |
| `indexOf(value: T) -> int?` | First index or `none` |
| `lastIndexOf(value: T) -> int?` | Last index or `none` |
| `slice(start: int, end: int) -> List<T>` | Copy of the half-open range; bounds are clamped |
| `join(sep: string) -> string` | Join a `List<string>` |
| `first() -> T?` | First element |
| `last() -> T?` | Last element |
| `sum() -> T` | Sum of int, float, byte, or char elements |
| `min() -> T?` | Smallest sortable element |
| `max() -> T?` | Largest sortable element |
| `map<U>(f: fn (T) -> U) -> List<U>` | Transform every element |
| `filter(f: fn (T) -> bool) -> List<T>` | Keep matching elements |
| `any(f) -> bool`, `all(f) -> bool` | Predicate over the list |
| `find(f) -> T?` | First match |
| `findIndex(f) -> int?` | Index of the first match |
| `count(f) -> int` | Number of matches |
| `fold<U>(init: U, f: fn (U, T) -> U) -> U` | Left fold |
| `reduce(f: fn (T, T) -> T) -> T?` | Fold without an initial value |
| `take(n: int) -> List<T>` | First `n` elements |
| `skip(n: int) -> List<T>` | All but the first `n` |
| `takeWhile(f) -> List<T>`, `skipWhile(f) -> List<T>` | Prefix/suffix by predicate |
| `enumerate() -> List<(int, T)>` | Index-value pairs |
| `zip(other: &List<T>) -> List<(T, T)>` | Pair elements up to the shorter length |
| `flatten() -> List<U>` | One level of nesting |
| `flatMap(f: fn (T) -> List<U>) -> List<U>` | Map and flatten |
| `sorted() -> List<T>` | Sorted copy |
| `reversed() -> List<T>` | Reversed copy |
| `distinct() -> List<T>` | Remove duplicate values |
| `dedup() -> List<T>` | Remove adjacent duplicates |
| `chunks(n: int) -> List<List<T>>` | Split into fixed-size groups |
| `windows(n: int) -> List<List<T>>` | Sliding windows |
| `intersperse(value: T) -> List<T>` | Insert a separator between elements |
| `partition(f) -> (List<T>, List<T>)` | Matching and non-matching elements |

`sort`, `sorted`, `min`, and `max` accept lists of `int`, `float`, `byte`, `char`, `bool`, or `string`. `sum` accepts `int`, `float`, `byte`, or `char`.

```pkl
var xs = [3, 1, 2]
xs.sort()
let doubled = xs.map((x: int) => x * 2)
let total = xs.fold(0, (acc: int, x: int) => acc + x)
println(str(doubled[0]) + " " + str(total))
```

Output:

```text
2 6
```

## Maps

```pkl
var counts = {"a": 1, "b": 2}
counts["c"] = 3
println(str(counts["a"]))
```

A map literal infers `Map<K, V>` and must be written on one line. A line break inside the braces is a parse error. `{}` is an empty block, not an empty map; construct an empty map with `Map<K, V>()`:

```pkl
let empty = Map<string, int>()
println(str(empty.len()))
```

Output:

```text
0
```

Reading a missing key returns the zero value of `V` rather than failing. Use `get` when absence matters:

```pkl
println(str(counts["z"]))
println(str(counts.get("z").unwrapOr(-1)))
```

Output:

```text
0
-1
```

### Map methods

| Signature | Behavior |
| --- | --- |
| `has(key: K) -> bool` | Key presence |
| `get(key: K) -> V?` | Value or `none` |
| `getOr(key: K, fallback: V) -> V` | Value or fallback |
| `remove(key: K) -> V?` | Remove and return the value |
| `keys() -> List<K>` | Keys |
| `values() -> List<V>` | Values |
| `entries() -> List<(K, V)>` | Key-value pairs |
| `len() -> int` | Entry count |
| `isEmpty() -> bool` | True when empty |
| `merge(other: Map<K, V>)` | Copy entries from `other`, overwriting duplicates |
| `clear()` | Remove every entry |

Iteration order is unspecified. `keys()`, `values()`, and `entries()` reflect the hash table layout, not insertion order.

Map keys use the same equality as `==` for every supported key type: `int`, `float`, `bool`, `char`, `byte`, `string`, `List<T>`, `Map<K, V>`, tuples, options, structs, and enums compare structurally, while classes and interfaces compare by identity. Two separately constructed value keys with equal contents address the same entry; two distinct class instances are distinct keys even when their fields match.

Float keys follow IEEE 754 equality: `-0.0` and `0.0` are the same key, and a NaN key never matches any lookup, including itself. A key list or map that mutates after insertion is not snapshotted yet, so mutating a composite key can still make an entry unreachable; use immutable keys or re-insert after mutation.

## Tuples

A tuple is a fixed-size group written `(A, B, ...)`. Elements are read by position:

```pkl
let pair = (1, "one")
println(str(pair[0]) + pair[1])
```

Output:

```text
1one
```

Tuples are destructured in `let` and in `match` patterns. They have no methods. `==` compares tuples structurally: same arity and element-wise equality, with nested composites compared recursively.

The unit type is `()`, written as empty parentheses. It is the result of functions that return nothing.

## Ranges

```pkl
let exclusive = 0..4
let inclusive = 0..=4
println(str(len(exclusive)))
println(str(len(inclusive)))
```

Output:

```text
4
5
```

`range(start, end)` is a builtin equivalent to `start..end`:

```pkl
println(str(len(range(0, 3))))
```

Output:

```text
3
```

A range is iterable, has a length, and supports index access. It is not a list, but `in` tests whether an integer lies in a range.

## Next

[Strings](strings.md) covers text and byte handling.
