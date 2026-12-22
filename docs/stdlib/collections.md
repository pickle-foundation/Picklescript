# Collections

The built-in `List` and `Map` cover most work. These modules add sets, bags, deques, stacks, queues, priority queues, ordered maps, LRU caches, and bit sets.

Modules on this page:

- [`std.collections.list`](#std-collections-list)
- [`std.collections.set`](#std-collections-set)
- [`std.collections.multiset`](#std-collections-multiset)
- [`std.collections.deque`](#std-collections-deque)
- [`std.collections.stack`](#std-collections-stack)
- [`std.collections.queue`](#std-collections-queue)
- [`std.collections.priorityqueue`](#std-collections-priorityqueue)
- [`std.collections.orderedmap`](#std-collections-orderedmap)
- [`std.collections.lru`](#std-collections-lru)
- [`std.collections.bitset`](#std-collections-bitset)

<a id="std-collections-list"></a>
## `std.collections.list`

List helpers that need an explicit element type, supplied as an example element.

```pkl
import * from std.collections.list
```

### Example

```pkl
import { sliceOf, filled, containsElem, indexOfElem } from std.collections.list

fn main() {
    let xs = [10, 20, 30]
    println(str(len(sliceOf(xs, 1, 9, 0))))
    println(str(len(filled(0, 3))))
    println(str(containsElem(xs, 20)))
    println(str(indexOfElem(xs, 30)))
}
```

Output:

```text
2
3
true
2
```

### Functions

| Function | Description |
| --- | --- |
| `fn sliceOf<T>(xs: List<T>, lo: int, hi: int, proto: T) -> List<T>` | A copy of `xs[lo..hi)` with clamping to `[0, len(xs)]` and `lo <= hi`. `proto` supplies the element type; any `T` value works. |
| `fn filled<T>(proto: T, count: int) -> List<T>` | A new list with `count` copies of `proto`. |
| `fn containsElem<T>(xs: List<T>, v: T) -> bool` | Whether `xs` contains a value equal to `v` (linear scan). |
| `fn indexOfElem<T>(xs: List<T>, v: T) -> int` | Index of the first value equal to `v` in `xs`, or -1. |


<a id="std-collections-set"></a>
## `std.collections.set`

A set over `List<T>` with linear membership. Construct it from an example element, such as `Set<int>(0)`.

```pkl
import * from std.collections.set
```

### Example

```pkl
import { Set } from std.collections.set

fn main() {
    let s = Set<int>(0)
    s.add(3)
    s.add(1)
    s.add(3)
    println(str(s.size()))
    println(str(s.contains(1)))
    println(str(s.remove(3)))
    println(str(s.size()))
}
```

Output:

```text
2
true
true
1
```

### `class Set<T>`

A `Set<T>` built on a `List<T>` with linear membership (`==` equality; no hash).

| Member | Description |
| --- | --- |
| `fn add(v: T)` | Add `v` when not already present (idempotent). |
| `fn contains(v: T) -> bool` | Whether `v` is a member. |
| `fn size() -> int` | Number of members. |
| `fn remove(v: T) -> bool` | Remove the first occurrence of `v`; `false` when not present. |
| `fn clear()` | Clear all members. |
| `fn toList() -> List<T>` | The members as a fresh list copy. |

Additional signatures:

| Member |
| --- |
| `constructor(proto: T)` |
| `var items: List<T>` |
| `var proto: T` |

### Functions

| Function | Description |
| --- | --- |
| `fn union<K>(a: Set<K>, b: Set<K>) -> Set<K>` | A new set containing the members of both `a` and `b`. |
| `fn intersect<K>(a: Set<K>, b: Set<K>) -> Set<K>` | The members of `a` that are also in `b`. |
| `fn difference<K>(a: Set<K>, b: Set<K>) -> Set<K>` | The members of `a` that are not in `b`. |


<a id="std-collections-multiset"></a>
## `std.collections.multiset`

A bag that counts occurrences of each distinct value. Construct it from an example element, such as `Multiset<int>(0)`.

```pkl
import * from std.collections.multiset
```

### `class Multiset<T>`

| Member | Description |
| --- | --- |
| `fn indexOf(v: T) -> int` | The index of `v` in `items`, or -1. |
| `fn add(v: T)` | Add one occurrence of `v`. |
| `fn addN(v: T, n: int)` | Add `n` occurrences of `v`; a non-positive `n` is ignored. |
| `fn remove(v: T) -> bool` | Remove one occurrence of `v`; `false` when `v` is absent. |
| `fn removeAll(v: T) -> int` | Remove every occurrence of `v`, returning how many were removed. |
| `fn countOf(v: T) -> int` | The number of occurrences of `v` (`0` when absent). |
| `fn contains(v: T) -> bool` | Whether `v` occurs at least once. |
| `fn size() -> int` | The total number of occurrences. |
| `fn uniqueSize() -> int` | The number of distinct values. |
| `fn keys() -> List<T>` | The distinct values, in insertion order. |
| `fn toList() -> List<T>` | Every occurrence, in insertion order (distinct values in the order they first appeared, each repeated by its count). |
| `fn clear()` | Remove every value. |

Additional signatures:

| Member |
| --- |
| `constructor(proto: T)` |
| `var items: List<T>` |
| `var counts: List<int>` |
| `var proto: T` |

### Functions

| Function | Description |
| --- | --- |
| `fn unionOf<K>(a: Multiset<K>, b: Multiset<K>) -> Multiset<K>` | A new multiset with the occurrences of both `a` and `b`. |


<a id="std-collections-deque"></a>
## `std.collections.deque`

A double-ended queue over `List<T>`. Construct it from an example element, such as `Deque<int>(0)`.

```pkl
import * from std.collections.deque
```

### Example

```pkl
import { Deque } from std.collections.deque

fn main() {
    let d = Deque<string>("")
    d.pushBack("b")
    d.pushFront("a")
    println(d.popFront().unwrapOr("?"))
    println(d.popBack().unwrapOr("?"))
    println(str(d.size()))
}
```

Output:

```text
a
b
0
```

### `class Deque<T>`

A double-ended queue built on `List<T>`. Live elements occupy `[head, len(items))`, so front pops are O(1) amortized with periodic compaction (`head > 64 && head * 2 > len`).

| Member | Description |
| --- | --- |
| `fn size() -> int` | Number of live elements. |
| `fn pushBack(v: T)` | Append `v` to the back. |
| `fn pushFront(v: T)` | Prepend `v` to the front. |
| `fn front() -> T?` | The front element; `none` when empty. |
| `fn back() -> T?` | The back element; `none` when empty. |
| `fn popFront() -> T?` | Remove and return the front element; `none` when empty. |
| `fn popBack() -> T?` | Remove and return the back element; `none` when empty. |
| `fn clear()` | Clear all elements. |

Additional signatures:

| Member |
| --- |
| `constructor(proto: T)` |
| `var items: List<T>` |
| `var head: int` |


<a id="std-collections-stack"></a>
## `std.collections.stack`

A LIFO stack over `Deque<T>`. Construct it from an example element, such as `Stack<int>(0)`.

```pkl
import * from std.collections.stack
```

### `class Stack<T>`

A LIFO stack built on `Deque<T>`.

| Member | Description |
| --- | --- |
| `fn push(v: T)` | Push `v` onto the top. |
| `fn pop() -> T?` | Remove and return the top; `none` when empty. |
| `fn peek() -> T?` | The top element; `none` when empty. |
| `fn size() -> int` | Number of elements. |
| `fn clear()` | Clear all elements. |

Additional signatures:

| Member |
| --- |
| `constructor(proto: T)` |
| `var d: Deque<T>` |


<a id="std-collections-queue"></a>
## `std.collections.queue`

A FIFO queue over `Deque<T>`. Construct it from an example element, such as `Queue<int>(0)`.

```pkl
import * from std.collections.queue
```

### `class Queue<T>`

A FIFO queue built on `Deque<T>`.

| Member | Description |
| --- | --- |
| `fn push(v: T)` | Enqueue `v` at the back. |
| `fn pop() -> T?` | Dequeue and return the front; `none` when empty. |
| `fn peek() -> T?` | The front element; `none` when empty. |
| `fn size() -> int` | Number of elements. |
| `fn clear()` | Clear all elements. |

Additional signatures:

| Member |
| --- |
| `constructor(proto: T)` |
| `var d: Deque<T>` |


<a id="std-collections-priorityqueue"></a>
## `std.collections.priorityqueue`

A binary-heap priority queue ordered by a caller-supplied comparison.

```pkl
import * from std.collections.priorityqueue
```

### Example

```pkl
import { PriorityQueue } from std.collections.priorityqueue

fn main() {
    let pq = PriorityQueue<int>(0, fn (a: int, b: int) -> bool { a < b })
    pq.push(5)
    pq.push(1)
    pq.push(3)
    println(str(pq.pop().unwrapOr(0)))
    println(str(pq.peek().unwrapOr(0)))
}
```

Output:

```text
1
3
```

### `class PriorityQueue<T>`

A priority queue: a binary heap over `List<T>` ordered by a caller comparison `cmp(a, b) -> bool` ("`a` precedes `b`"). Heap-invariant (min-heap when `cmp` is `a < b`). Stores the comparator as a function value.

| Member | Description |
| --- | --- |
| `fn size() -> int` | Number of elements. |
| `fn push(v: T)` | Push `v` onto the heap. |
| `fn pop() -> T?` | Remove and return the top; `none` when empty. |
| `fn peek() -> T?` | The top element; `none` when empty. |

Additional signatures:

| Member |
| --- |
| `constructor(proto: T, order: fn (T, T) -> bool)` |
| `var items: List<T>` |
| `var cmp: fn (T, T) -> bool` |


<a id="std-collections-orderedmap"></a>
## `std.collections.orderedmap`

A key/value map that keeps insertion order. Construct it from example key and value elements, such as `OrderedMap<int, string>(0, "")`.

```pkl
import * from std.collections.orderedmap
```

### Example

```pkl
import { OrderedMap } from std.collections.orderedmap

fn main() {
    let om = OrderedMap<string, int>("", 0)
    om.set("b", 2)
    om.set("a", 1)
    for (k in om.keyList()) {
        println(k + "=" + str(om.get(k).unwrapOr(0)))
    }
}
```

Output:

```text
b=2
a=1
```

### `class OrderedMap<K, V>`

An insertion-ordered key/value map over two parallel lists (key equality via `==`; linear lookup). Distinct from the native `Map` in that iteration order is the insertion order.

| Member | Description |
| --- | --- |
| `fn size() -> int` | Number of entries. |
| `fn has(k: K) -> bool` | Whether `k` is a key. |
| `fn get(k: K) -> V?` | The value for `k`; `none` when `k` is absent. |
| `fn set(k: K, v: V) -> bool` | Set the value for `k`, appending when `k` is new; `true` when inserted. |
| `fn remove(k: K) -> bool` | Remove `k`; `false` when absent. Keeps the remaining order. |
| `fn keyList() -> List<K>` | The keys in insertion order (fresh copy). |
| `fn valueList() -> List<V>` | The values in insertion order (fresh copy). |
| `fn clear()` | Clear all entries. |

Additional signatures:

| Member |
| --- |
| `constructor(keyProto: K, valueProto: V)` |
| `var keys: List<K>` |
| `var values: List<V>` |


<a id="std-collections-lru"></a>
## `std.collections.lru`

A fixed-capacity least-recently-used cache with linear lookup. Construct it from example key and value elements.

```pkl
import * from std.collections.lru
```

### `class LruCache<K, V>`

A fixed-capacity least-recently-used cache over parallel `List`s (key equality via `==`; linear lookup). The key list is kept in least-to-most-recent order: reads and writes move a key to the end, and a new entry past capacity evicts the key at the front.

| Member | Description |
| --- | --- |
| `fn capacity() -> int` | The configured capacity (never below 1). |
| `fn size() -> int` | Number of entries currently held. |
| `fn isEmpty() -> bool` | Whether the cache is empty. |
| `fn evictions() -> int` | How many entries have been evicted since construction or `resetStats`. |
| `fn resetStats()` | Clear the eviction counter (entries are kept). |
| `fn has(k: K) -> bool` | Whether `k` is present without changing its recency. |
| `fn get(k: K) -> V?` | The value for `k`, marking it most recently used; `none` when absent. |
| `fn peek(k: K) -> V?` | The value for `k` without changing its recency; `none` when absent. |
| `fn touch(k: K) -> bool` | Mark `k` most recently used; `false` when absent. |
| `fn put(k: K, v: V) -> V?` | Insert or update `k`, marking it most recently used. When this grows the cache past capacity, the least recently used entry is dropped and its value returned; otherwise the result is `none` (an update of an existing key is not an eviction). |
| `fn remove(k: K) -> bool` | Remove `k`; `false` when absent. Does not count as an eviction. |
| `fn clear()` | Drop every entry (the eviction counter is kept). |
| `fn oldestKey() -> K?` | The key that would be evicted next; `none` when empty. |
| `fn newestKey() -> K?` | The most recently used key; `none` when empty. |
| `fn keyList() -> List<K>` | Keys from least to most recently used (fresh copy). |
| `fn valueList() -> List<V>` | Values in matching recency order (fresh copy). |

Additional signatures:

| Member |
| --- |
| `constructor(keyProto: K, valueProto: V, capacity: int)` |
| `var keys: List<K>` |
| `var values: List<V>` |
| `var limit: int` |
| `var evicted: int` |


<a id="std-collections-bitset"></a>
## `std.collections.bitset`

A fixed-size bit set with dense byte storage.

```pkl
import * from std.collections.bitset
```

### `class BitSet`

| Member | Description |
| --- | --- |
| `fn bitCount() -> int` | The number of bits this set holds. |
| `fn byteCount() -> int` | The number of bytes backing the set (`(bitCount() + 7) / 8`). |
| `fn get(i: int) -> bool` | The bit at `i`; `false` when `i` is outside the set. |
| `fn set(i: int)` | Set the bit at `i` (ignored when outside the set). |
| `fn clear(i: int)` | Clear the bit at `i` (ignored when outside the set). |
| `fn setTo(i: int, v: bool)` | Set the bit at `i` to `v` (ignored when `i` is outside the set). |
| `fn flip(i: int)` | Toggle the bit at `i` (ignored when outside the set). |
| `fn clearAll()` | Clear every bit. |
| `fn setAll()` | Set every bit. |
| `fn flipAll()` | Toggle every bit. |
| `fn count() -> int` | The number of set bits. |
| `fn isEmpty() -> bool` | Whether no bit is set. |
| `fn isFull() -> bool` | Whether every bit is set (true for a zero-size set). |
| `fn nextSetBit(start: int) -> int` | The index of the first set bit at or after `start`, or `-1`. |
| `fn nextClearBit(start: int) -> int` | The index of the first clear bit at or after `start`, or `-1`. |
| `fn toBytes() -> List<byte>` | A fresh copy of the backing bytes (trailing padding bits are zero). |
| `fn toString() -> string` | The bits as `'0'`/`'1'` characters, bit 0 first. |

Additional signatures:

| Member |
| --- |
| `constructor(nbits: int)` |
| `var nbits: int` |
| `var words: List<byte>` |

### Functions

| Function |
| --- |
| `fn byteCountOf(nbits: int) -> int` |

