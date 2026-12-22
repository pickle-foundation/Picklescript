# Unsafe code

`unsafe { ... }` unlocks raw pointers and the raw memory builtins. The checker does not verify bounds, lifetimes, aliasing, or initialization inside the block.

## Pointers

A pointer type is written `*T`. `&x` takes the address of a local, and `*p` dereferences:

```pkl
fn main() {
    unsafe {
        let x = 5
        let p = &x
        println(str(*p))
    }
}
```

Output:

```text
5
```

Pointer member access auto-dereferences: `p.field` reads through the pointer. Indexing a pointer reads or writes the element at that offset.

## Allocation

`alloc(T, count)` returns a `*T` to `count` elements of a scalar type. The memory is uninitialized. The current checker accepts `int`, `float`, `bool`, and `char` element types.

```pkl
unsafe {
    let q: *int = alloc(int, 2)
    q[0] = 7
    q[1] = 8
    println(str(q[0] + q[1]))
    free(q)
}
```

Output:

```text
15
```

`alloc` memory is not managed by the garbage collector. Every successful `alloc` needs a matching `free`. A double free or a use after free is undefined behavior.

Because the memory is uninitialized, zero it before relying on its contents:

```pkl
memset(q, 0, 2 * sizeof(int))
```

## `memcpy` and `memset`

Both take byte counts, not element counts:

```pkl
memcpy(dst, src, count * sizeof(int))
memset(dst, 0, count * sizeof(int))
```

`memcpy` requires non-overlapping regions. `memset` writes the low byte of its second argument to every byte.

## `view`

`view(obj)` returns a `*int` to the object's raw bytes. It accepts strings, lists, maps, tuples, classes, structs, enums, interfaces, options, ranges, and streams. The layout is implementation-defined; use it only with code that knows the runtime representation.

## `sizeof`

`sizeof(T)` returns the size of a type in bytes. It is a compile-time constant expression.

```pkl
println(str(sizeof(int)))
println(str(sizeof(byte)))
```

Output:

```text
8
1
```

## Garbage collection

Ordinary objects are managed by the runtime collector. The raw builtins `gcCollect(force: bool)`, `gcAllocationsSinceGc()`, `gcBytesSinceGc()`, and `gcCollectionCount()` expose collector state for diagnostics. They do not affect `alloc` memory.

Classes and structs can also opt out of collection with `#[manualAlloc]`, which gives the value an explicit owner and a checked `.free()`. That is a safe-code mechanism and is separate from raw `alloc`. See [Ownership and manual allocation](ownership.md).

## Rules

- Raw pointers are only valid inside an `unsafe` block.
- A pointer does not carry a length. The caller must track the element count.
- `alloc` returns uninitialized memory. Read it only after writing it.
- `free` does not null the pointer. Do not use it afterward.
- Passing a pointer to code that stores it beyond the allocation's lifetime is undefined behavior.

## Next

[Limitations](limitations.md) lists the known gaps in the current implementation.
