# Ownership and manual allocation

By default every class and struct instance is managed by the runtime garbage collector. You do not free it, and the collector reclaims it once no live value refers to it.

`#[manualAlloc]` opts a class or struct allocation out of that model and gives it an explicit owner. The checker then enforces a single-owner discipline: exactly one binding, parameter, field, or return value owns the allocation, and the owner releases it with `.free()`.

Manual allocation is for long-lived buffers and objects whose lifetime you can name precisely. It does not make code faster by itself, and it does not turn PickleScript into a language without a collector; ordinary objects keep using the collector.

## Taking ownership

Mark the binding:

```pkl
class Buffer {
    var bytes: List<int>
    constructor(size: int) {
        this.bytes = []
        var i = 0
        while (i < size) {
            this.bytes.push(0)
            i = i + 1
        }
    }
}

fn main() {
    #[manualAlloc] let buffer = Buffer(4)
    println(str(buffer.bytes.len()))
    buffer.free()
}
```

Output:

```text
4
```

The attribute is only accepted on a class or struct value (E0401):

```pkl
#[manualAlloc] let n = 5   // error: requires a class or struct type
```

A `#[manualAlloc]` binding cannot be overwritten (E0505). Free it, then bind a new value.

## Moving ownership

Assigning one manual binding to another moves the allocation:

```pkl
#[manualAlloc] let first = Buffer(4)
#[manualAlloc] let second = first
second.free()
```

After the move, `first` is dead. Reading it, passing it, or freeing it is an error (E0501):

```text
error[E0501] -- use of `first` after it was moved
```

There is no copy and no reference count. One allocation has one live owner at a time.

## Releasing

`.free()` is only available on a manual binding (E0503). It releases the allocation immediately, runs the object's finalizer if it has one, and releases every owned field the object holds.

```pkl
#[manualAlloc] let buffer = Buffer(4)
buffer.free()
```

Freeing twice, or using the value after freeing it, is a compile error (E0501, E0502). The checker does not null the name; the binding simply becomes unusable.

A manual allocation that is never freed leaks. The collector tracks the allocation but does not reclaim it while it is adopted as manual.

## Owned parameters

A parameter marked `#[manualAlloc]` takes ownership of its argument. The callee is responsible for freeing it.

```pkl
fn sizeOf(#[manualAlloc] buffer: Buffer) -> int {
    let n = buffer.bytes.len()
    buffer.free()
    n
}

fn main() {
    #[manualAlloc] let buffer = Buffer(4)
    println(str(sizeOf(buffer)))
}
```

Passing a manual binding to an owned parameter moves it, so the caller cannot use it afterwards. A fresh allocation can be passed directly:

```pkl
println(str(sizeOf(Buffer(4))))
```

Passing anything else to an owned parameter is an error (E0504).

The same attribute works on a method parameter. The method takes ownership of the argument and can free it inside its body:

```pkl
class Sink {
    fn consume(#[manualAlloc] buffer: Buffer) {
        buffer.free()
    }
}
```

An interface method declaration is part of the call contract. A call through an interface-typed receiver applies the ownership flags written on the declaration, and every implementation or override must repeat them exactly. Changing the flags in the implementation is an error, as is calling `consume` with a managed argument through the interface.

```pkl
interface Sink {
    fn consume(#[manualAlloc] buffer: Buffer)
}
```

## Owned results

A function marked `#[manualAlloc]` returns an allocation owned by its caller:

```pkl
#[manualAlloc]
fn makeBuffer(size: int) -> Buffer {
    Buffer(size)
}

fn main() {
    #[manualAlloc] let buffer = makeBuffer(4)
    buffer.free()
}
```

The caller must bind the result with `#[manualAlloc] let`, pass it to an owned parameter, or return it from another `#[manualAlloc]` function. Dropping the result on the floor is an error (E0506) because the allocation would leak.

## Owned fields

A field marked `#[manualAlloc]` makes its containing object responsible for that allocation. The field needs an initializer, and an untyped field needs an annotation:

```pkl
class Pool {
    #[manualAlloc] var buffer: Buffer = Buffer(64)
}

fn main() {
    #[manualAlloc] let pool = Pool()
    println(str(pool.buffer.bytes.len()))
    pool.free()
}
```

When the containing object is freed, its owned fields are released too. Reassigning an owned field releases the old value first:

```pkl
pool.buffer = Buffer(128)
```

Assigning a manual binding into a managed field, a managed local, or an indexed collection slot is rejected (E0504). An owned value has to stay in an owned position. The same applies to a managed call argument and to a list, map, or tuple literal: move the value to an owned position, or free it.

Reading an owned field into a managed local, argument, or collection element is rejected too, and so is returning it from a function. The field remains the owner, so the read may use the value through the field but cannot create a second owner. Use `pool.buffer.bytes.len()` or free the containing object instead.

## Errors

| Code | Meaning |
| --- | --- |
| E0401 | `#[manualAlloc]` is used on a non-class/struct value, a static, a constant, or a field without an initializer |
| E0501 | The value is used after `.free()` or after its ownership moved |
| E0502 | The binding is freed twice |
| E0503 | `.free()` is used on a binding that does not own its allocation |
| E0504 | A manual value reaches an owning position without being moved or freshly allocated |
| E0505 | A manual binding is overwritten, or a manual value is returned from a function that does not declare it |
| E0506 | The owned result of a `#[manualAlloc]` call is discarded |

Run `pklc explain E0501` for the long form of any of these.

## Limits

The checker follows ownership through locals, owned parameters, owned results, and owned fields. It is not a borrow checker and it does not track aliases created through `unsafe` raw pointers or native code. Once a pointer to a manual allocation escapes, the usual manual memory rules apply and the compiler cannot catch a use after free.

Manual allocation applies to classes and structs. Lists, maps, strings, tuples, optionals, and function values are always managed.

## See also

- [Unsafe code](unsafe.md) for raw pointers and `alloc`/`free`, which are a separate, unmanaged mechanism.
- [Classes](classes.md) and [Structs](structs.md) for the object model.
- [Environment variables](../reference/environment.md) for collector controls such as `PKL_NO_AUTO_GC` and `PKL_GC_THRESHOLD`.
