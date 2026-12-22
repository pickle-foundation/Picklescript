# Concurrency

Tasks, channels, mutexes, condition variables, semaphores, atomics, and one-shot initialization.

Modules on this page:

- [`std.thread`](#std-thread)

<a id="std-thread"></a>
## `std.thread`

Tasks, channels, mutexes, condition variables, semaphores, atomics, and one-shot initialization.

```pkl
import * from std.thread
```

### Example

```pkl
import { spawn, Channel, AtomicInt } from std.thread

fn main() {
    let ch = Channel(2)
    let worker = spawn(fn () {
        ch.send(7)
        ch.send(9)
    })
    println(str(ch.recv()))
    println(str(ch.recv()))
    println(str(worker.join()))
    ch.close()
    println(str(ch.closed()))

    let counter = AtomicInt(0)
    let a = spawn(fn () {
        let _ = counter.add(1)
    })
    a.join()
    println(str(counter.load()))
}
```

Output:

```text
7
9
true
true
1
```

### `class Task`

A handle to a task running on its own OS thread.

| Member | Description |
| --- | --- |
| `fn id() -> int` | The thread id the task runs on (also `currentId()` inside it). |
| `fn join() -> bool` | Wait for the task to finish. `true` when it completed without a failed assert; `false` when its body failed and `message()` explains why. |
| `fn finished() -> bool` | Whether the task has finished already (coming from inside the task, this reports that task's completion - which the task itself caused). |
| `fn message() -> string?` | The failure message when the task failed; `none` otherwise. |

Heap ownership: a task allocates from its own arena chunk while it runs, and a collection from any thread covers every registered task. When a task's body returns, its unused chunk tail and the dead spans the sweep released from its chunk go back to the process-wide free buckets, so the next task reuses them. A spawn-per-request server therefore grows with its live set, not with every byte it has ever allocated.

Additional signatures:

| Member |
| --- |
| `constructor(h: int)` |
| `var h: int` |

### `class Channel`

A bounded channel of `int` values. `send` blocks while the buffer is full, `recv` blocks while it is empty; the accompanying `trySend`/`tryRecv` never block. A closed channel keeps its buffered values readable, then rejects further sends (loud) and reads (loud).

| Member | Description |
| --- | --- |
| `fn send(v: int)` | Put `v` in, blocking until a slot frees up. |
| `fn trySend(v: int) -> bool` | Put `v` in only when there is room right now. |
| `fn recv() -> int` | Take a value out, blocking until one is available. |
| `fn tryRecv() -> int?` | Take a value out if one is there; `none` when empty (closed or not). |
| `fn close()` | Mark the channel closed. |
| `fn closed() -> bool` | Whether the channel has been closed. |
| `fn cap() -> int` | The capacity (how many values fit before a send blocks). |
| `fn len() -> int` | Number of values buffered right now. |

Additional signatures:

| Member |
| --- |
| `constructor(cap: int)` |
| `var h: int` |

### `class Mutex`

A mutual-exclusion lock.

| Member | Description |
| --- | --- |
| `fn lock()` | Take the lock, blocking until free. |
| `fn tryLock() -> bool` | Take the lock without blocking. `true` when it was taken. |
| `fn unlock()` | Release the lock. |

Additional signatures:

| Member |
| --- |
| `constructor()` |
| `var h: int` |

### `class CondVar`

A condition variable, always used together with a [`Mutex`].

| Member | Description |
| --- | --- |
| `fn signal()` | Wake one task parked in `wait`. |
| `fn broadcast()` | Wake every task parked in `wait`. |
| `fn wait(m: Mutex)` | Release `m` and sleep until signalled, then re-take `m`. |

Additional signatures:

| Member |
| --- |
| `constructor()` |
| `var h: int` |

### `class Semaphore`

A counting semaphore.

| Member | Description |
| --- | --- |
| `fn acquire(n: int)` | Take `n` permits, blocking until available. |
| `fn tryAcquire(n: int) -> bool` | Take `n` permits without blocking. |
| `fn release(n: int)` | Give `n` permits back. |

Additional signatures:

| Member |
| --- |
| `constructor(permits: int)` |
| `var h: int` |

### `class AtomicInt`

An atomic integer shared across tasks.

| Member | Description |
| --- | --- |
| `fn load() -> int` | Read the current value. |
| `fn store(value: int)` | Overwrite the current value. |
| `fn add(delta: int) -> int` | Add `delta`, returning the previous value. |
| `fn cas(expected: int, value: int) -> bool` | Set to `value` only when it still equals `expected`; `true` when it was. Returns the previous value either way. |

Additional signatures:

| Member |
| --- |
| `constructor(value: int)` |
| `var h: int` |

### `class Once`

Runs a body exactly once, no matter how many callers race for it.

| Member | Description |
| --- | --- |
| `fn done() -> bool` | Whether the body has run already. |
| `fn run(body: fn()) -> bool` | Run `body` unless this task (or another) already did. `true` when this caller ran the body; `false` when the work already happened. |

Additional signatures:

| Member |
| --- |
| `constructor()` |
| `var h: int` |

### Functions

| Function | Description |
| --- | --- |
| `fn spawn(body: fn()) -> Task` | Start `body` (a zero-argument closure must be `.spawn`ed with a shared handle, since the closure carries the state) on a fresh OS thread and return a `Task` for it. |
| `fn taskCount() -> int` | Number of task threads alive right now (at least 1, this one). |
| `fn currentId() -> int` | The thread id of the caller. |
| `fn sleep(ms: int)` | Sleep this task for `ms` milliseconds. |
| `fn yieldNow()` | Hint the scheduler to let another task run. |

