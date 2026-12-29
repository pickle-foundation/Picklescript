# Exceptions

PickleScript exceptions carry a `string` payload. `throw` raises, `try`/`catch` handles, and `finally` runs on every exit from the protected block.

## `throw`

```pkl
fn risky(n: int) -> int {
    if (n < 0) {
        throw "negative: " + str(n)
    }
    n * 2
}
```

The operand must be a `string`. There are no exception classes or typed payloads.

## `try` and `catch`

`try` can be used as a statement or as an expression whose value is the body's
value on success or the handler's value when a throw is caught. A `try` block
must be followed by `catch`, `finally`, or both.

```pkl
try {
    println(str(risky(3)))
    println(str(risky(-1)))
} catch (err) {
    println("caught: " + err)
} finally {
    println("finally")
}
```

Output:

```text
6
caught: negative: -1
finally
```

The catch binding has type `string`. A `throw` inside a catch block propagates to the next enclosing handler:

```pkl
try {
    try {
        throw "inner"
    } catch (e) {
        throw "wrapped: " + e
    }
} catch (e) {
    println(e)
}
```

Output:

```text
wrapped: inner
```

## `finally`

`finally` runs on normal completion, on `return`, on `break`, and on `continue`. It runs before the function returns and before the loop resumes.

```pkl
for (n in [1, 2, 3]) {
    try {
        if (n == 2) {
            continue
        }
        if (n == 3) {
            break
        }
        println("body " + str(n))
    } finally {
        println("cleanup " + str(n))
    }
}
```

Output:

```text
body 1
cleanup 1
cleanup 2
cleanup 3
```

A `return` in `try` still evaluates the return value before `finally` runs. A `return` in `finally` overrides an earlier return, so avoid it.

## Uncaught exceptions

An exception that reaches `main` prints:

```text
uncaught exception: <payload>
```

and exits with status 1. The message goes to standard error. The process does not print a stack trace.

## Scope

In expression position the body and `catch` handler tail values must be
compatible; a `try` with only `finally` takes the body's type. For example,
`let x = try { risky() } catch (e) { -1 }` assigns the returned value or `-1`.

Runtime aborts are not exceptions. A failed `as` cast, a failed `unwrap` on `none`, an out-of-bounds index, a nonexhaustive `match`, a failed `assert`, or a channel/pickled-handle misuse terminates the process immediately. `catch` never sees one, `finally` does not run, and the exit status is 1. The message goes to standard error:

```text
fatal: pickle: unwrapped none value
```

There is no payload and no stack trace, so validate inputs and use `unwrapOr` where the program must survive. Only `throw` is catchable.

Exceptions thrown inside an `async` task or a spawned thread have task-specific behavior. See [Concurrency](concurrency.md).

## Next

[Modules](modules.md) covers file layout and imports.
