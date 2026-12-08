# GC and shadow-root contract

This document is the contract the runtime and both backends implement for the
0.3.0 backend redesign. It describes behavior that already exists. If the code
and this document disagree, the disagreement is a bug and needs a test before
either side changes.

Sources of truth:

- `runtime/gc/abi_shadow.pkl`: thread registry, frame chains, push/pop, polling
  state.
- `runtime/gc/abi_gcengine.pkl`: mark roots, shadow walk, sweep.
- `runtime/gc/memory.pkl`: non-moving heap.
- `compiler/backend/roots.pkl`: the shared root plan both targets use.
- `compiler/isa/x64/sel.pkl` and `compiler/isa/a64/sel.pkl`: materialization of
  the plan.

## 1. Heap model

The collector is a non-moving mark-and-sweep collector.

- A live object never changes address during collection. There is no
  forwarding, no evacuation and no read or write barrier.
- Collection frees dead spans and coalesces free space. It never rewrites a
  live pointer and never moves an object.
- Roots are read, not updated. A root slot holding a valid object before a
  collection still holds the same valid object after it.
- Collection is synchronous on a mutator thread. The allocation threshold, an
  explicit `pickle_gc_collect`, or a safepoint poll can trigger it. There is no
  asynchronous collector that moves objects under a running mutator.
- The automatic trigger asks `abiEngineAdaptiveNext` after every cycle. The
  next threshold is the surviving registered bytes plus an interval: the
  largest of the 8 MiB floor, the live set, twice the live growth since the
  previous cycle, and twice the bytes allocated during the cycle, with the
  interval capped at 2 GiB. The trigger therefore always sits above the live
  set, and a high-churn workload grows its interval geometrically instead of
  collecting at the floor forever.
- `abiEngineTimeAdjusted` then applies measured cost. When the previous cycle
  took more than one eighth of the mutator time that bought it, the interval
  grows by the observed ratio, doubled, capped at sixteen times and at the
  2 GiB interval cap. Byte pressure alone cannot price a cycle: the compiler
  keeps most of its graph in list and map spans, which register no object of
  their own, so a header-only byte count stays near the floor while each cycle
  traces gigabytes of span words. A cycle under the target keeps the byte
  policy's own answer, so the interval falls back once a heavy phase ends.
  `PKL_GC_THRESHOLD` pins the threshold and `PKL_NO_AUTO_GC` disables
  automatic collection.
- The membership set used by the mark walk and the mark worklist are reused
  across cycles. The set retires old slots by bumping an epoch stamp, so a
  reused table never reports a previous cycle's member and no per-cycle clear
  is required.

If the heap ever becomes moving, every root source, every raw pointer held in a
global or native section, and every cached register copy must change in the
same design. This document then no longer applies.

## 2. Shadow frame layout

A shadow frame is a real stack allocation. The frame base points at its first
header word.

| offset | contents |
| :----- | :------- |
| `+0` | `prev`, the enclosing frame base, 0 for the first frame |
| `+8` | packed header: `(tag << 56) | (totalK << 32) | ncells` |
| `+16 + 8*i` | cell `i`, an 8-byte managed root slot |

- `ncells` is the number of cells and occupies the low 32 bits.
- `totalK` is the planned frame body in bytes: every shadow cell, non-managed
  home and register save area, and occupies bits 32 through 55. It excludes
  the saved frame record and any ABI call-scratch area the prologue adds.
- The tag is 90 and occupies the top byte. It is reserved for validation and
  diagnostics; the collector does not inspect it.
- The collector reads the low 32 bits of the packed word and scans exactly
  that many cells. It ignores the tag and `totalK`.
- The frame occupies `16 + 8 * ncells` bytes at its base. `totalK` is 16-byte
  aligned and is at least the shadow frame size.
- Cells are 8-byte aligned and zeroed by the prologue when a frame is emitted.

The tag and `totalK` must still be written. They are what makes a malformed
frame detectable by tooling and what the safepoint tests assert.

## 3. Push and pop

- `pickle_shadow_push(base)` links `base` at the head of the calling thread's
  frame chain. It stores the previous head in `base[0]`.
- `pickle_shadow_pop(base)` verifies that `base` is the current head, restores
  `base[0]` as the new head, and clears `base[0]`.
- The frame base is passed in the first integer argument register of the
  target ABI: `rdi` for SysV x86-64, `rcx` for Win64, `x0` for AAPCS64.
- Frames are strictly LIFO per thread. A pop out of order exits the process.
- The prologue pushes the frame after incoming parameters are seeded. The
  epilogue pops it after the escaped-throw check and before the return value is
  loaded, so the frame is still live if reporting allocates.
- The frame covers the whole body. Any call can collect, so there is no
  shrink-wrapping in 0.3.0.
- A function with zero cells emits no push, no pop and no frame initialization.
  The shadow API bodies themselves are zero-cell, which is why they cannot
  instrument themselves.

## 4. Threads and registry

- Each OS thread participates in its own frame chain. The chain head lives in
  the thread's runtime node, reached through a TLS slot.
- A thread registers lazily on its first push or explicit registration. Ids
  start at 1 and are never reused.
- Unregistering is for end-of-life threads only. It removes the node and its
  chain. No suite may unregister the running harness thread.
- The collector walks every registered thread's chain under the registry lock.
  It parks running threads first. A thread in a native section is not parked
  and must not touch the managed heap until it leaves the native section and
  polls.
- Spawned task entry points are ordinary functions. They get the same frame
  plan as any other function.

## 5. Root sources

The collector marks from all of these:

1. Every cell of every shadow frame of every registered thread.
2. Static root cells registered with `pickle_gc_root_add`: managed top-level
   globals and managed class statics. `pkl_globals_init` registers every
   managed global slot before it evaluates any initializer. Both `str` and
   `*T` globals are registered.
3. The manual-object registry.
4. Per-thread temporary-root leases.
5. A thread's pending exception payload.
6. The collector's own in-flight allocations and publication worklist.

Every source above is a word that holds either 0 or an 8-aligned object
address. The shadow walk enqueues a cell only through the registered-object
set, so a stale or non-object word cannot become an edge by itself.

## 6. Root plan rules for compiled functions

The plan for one function is computed by `compiler/backend/roots.pkl` and
materialized by the target. `planRoots` assigns cells and decides whether a
frame is needed; `assignHomes` reserves the stack homes below the shadow frame,
using width-aware placement on x64 and one cell per home on ARM64. Each target
then adds only its own save areas and alignment.

- A managed local or temporary has its shadow cell as its home. A register may
  hold a cached copy, but the cell is authoritative and is written before the
  next instruction can observe the value.
- A managed value may be live only in a register at a safepoint when one of
  these holds:
  - the value is a constant with no cell and is rematerialized at every use;
  - the value is a managed slot pinned to a callee-saved register in a
    function that cannot reach a collection (`mayGC` is false for it).
- A function that can collect must not pin a managed slot. The collector does
  not scan registers.
- Every managed slot and temporary that owns a cell keeps that cell for the
  whole function. Cells are not shared between values with disjoint live
  ranges, and a dead value's cell is not cleared.
- All cells are roots from push to pop. A stale cell therefore retains the
  object it last held until the cell is overwritten or the frame is popped.
  This is conservative retention, not a leak of reachable state. Any future
  cell-reuse optimization must clear the cell or prove the ranges cannot
  overlap at a collection.
- A frame is emitted only when `ncells > 0`, the function can reach a
  collecting call, the function is not part of the shadow API, and a managed
  cell can be live across a collecting call. Address-taken managed slots force
  a frame when any collecting call exists, because the pointer can be written
  through at any time.
- When no frame is emitted, the reserved cells are ordinary stack homes. No
  collector can observe them at a live point.
- Poll sites are loop headers in spawn-capable images and calls that can
  allocate or collect. The frame is already pushed at every poll.

## 7. Invariants to test

- Both targets produce the same cell count and the same cell assignment for a
  function with the same rematerialization and pin exclusions.
- The packed header equals `(90 << 56) | (totalK << 32) | ncells`.
- `ncells` counts cells, not the header.
- `shadowed` implies `ncells > 0`, a push, a pop and zeroed cells.
- A managed slot or temporary has a cell unless it is rematerializable or a
  non-collecting managed pin.
- x64 pins a managed slot only when `mayGC` is false for the function.
- ARM64 has no managed pins.
- The frame base is passed in the first integer argument register.

## 8. Not part of the contract

These are future work and need their own tests before they change the rules:

- moving or compacting collection;
- register-map roots instead of shadow cells;
- per-safepoint cell liveness masks or cell reuse;
- shrink-wrapped frames;
- any collector that runs while a mutator thread is not parked.
