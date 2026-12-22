# Concurrency

Concurrency has two separate mechanisms: `async`/`await` for deferred computation and OS threads for parallel execution.

## `async` and `await`

Calling an `async fn` does not run the body. It returns a zero-argument function value, the future:

```pkl
var runs: int = 0

async fn work(n: int) -> int {
    runs = runs + 1
    return n * 2
}

fn main() {
    let future = work(5)
    println("after call runs=" + str(runs))
    println(str(await future))
    println("after await runs=" + str(runs))
    println(str(await future))
    println("after second runs=" + str(runs))
}
```

Output:

```text
after call runs=0
10
after await runs=1
10
after second runs=2
```

`await` drives the body inline on the calling thread. It does not spawn a thread, and the result is not memoized: awaiting the same future twice runs the body twice. To run work concurrently, wrap it in `spawn` or `task`.

`await` accepts only a zero-argument function type `() -> T`. Awaiting any other value is a compile error. An `async fn` can await another future internally.

Async lambdas use `async fn`:

```pkl
let g = async fn (n: int) -> int { n + 1 }
println(str(await g(41)))
```

Output:

```text
42
```

An `async fn` with an inferred return type returns `() -> R`; the checker wraps the body result in a future.

## Threads

`std.thread` provides OS threads:

```pkl
import { spawn, AtomicInt } from std.thread

fn main() {
    let count = AtomicInt(0)
    let t1 = spawn(fn () {
        let _ = count.add(1)
    })
    let t2 = spawn(fn () {
        let _ = count.add(1)
    })
    t1.join()
    t2.join()
    println(str(count.load()))
}
```

Output:

```text
2
```

`spawn(body)` starts a fresh OS thread and returns a `Task`. `body` must be a zero-argument function that returns nothing.

### `Task`

| Member | Behavior |
| --- | --- |
| `id() -> int` | Runtime thread id |
| `join() -> bool` | Wait for completion; `false` when the body failed |
| `finished() -> bool` | Non-blocking completion check |
| `message() -> string?` | Failure message when available |

A `throw` inside a spawned body makes `join()` return `false`, but `message()` is not guaranteed to contain the thrown text in the current runtime. A failed `assert` aborts the process rather than being contained by `join()`.

The raw `task { ... }` form returns an integer handle, and `thread_join(handle)` waits for it:

```pkl
let handle = task {
    println("worker")
}
println(str(thread_join(handle)))
```

`task` bodies take no parameters and return nothing. `taskCount()` reports the number of live task threads, including the caller.

## Channels

`Channel` is a bounded FIFO of `int` values. It is not generic.

| Member | Behavior |
| --- | --- |
| `send(v: int)` | Block until a slot is free, then enqueue |
| `trySend(v: int) -> bool` | Enqueue only if a slot is free |
| `recv() -> int` | Block until a value is available |
| `tryRecv() -> int?` | Dequeue or return `none` |
| `close()` | Mark closed |
| `closed() -> bool` | Closure state |
| `cap() -> int` | Capacity |
| `len() -> int` | Buffered values |

A closed channel drains its buffered values, then rejects further sends and reads loudly. `tryRecv` returns `none` on an empty channel whether it is closed or not.

## Synchronization

| Type | API |
| --- | --- |
| `Mutex` | `lock()`, `tryLock() -> bool`, `unlock()` |
| `CondVar` | `wait(mutex)`, `signal()`, `broadcast()` |
| `Semaphore` | `acquire(n)`, `tryAcquire(n) -> bool`, `release(n)` |
| `Once` | `run(body: fn()) -> bool`, `done() -> bool` |
| `AtomicInt` | `load() -> int`, `store(value)`, `add(delta) -> int`, `cas(expected, value) -> bool` |

`CondVar.wait` releases the mutex and reacquires it before returning. Always wait in a loop that rechecks the predicate:

```pkl
mutex.lock()
while (!ready.load()) {
    cv.wait(mutex)
}
mutex.unlock()
```

`Once.run` returns `true` only for the caller that actually ran the body. `AtomicInt.add` returns the previous value. `AtomicInt.cas` returns whether the exchange happened.

## Scheduling

`sleep(ms)` parks the calling task and releases the runtime lock. `yieldNow()` hints the scheduler to run another task. Threads are preemptively scheduled by the OS, not cooperatively by `await`.

## Shared state

Globals and heap objects are shared by all tasks. A plain `var` or class field accessed from multiple threads is a data race. Use `AtomicInt` for counters, `Mutex` for compound updates, or confine state to one task and communicate through a channel.

## Next

[Testing](testing.md) covers the test harness.
