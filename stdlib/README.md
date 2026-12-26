# PickleScript Standard Library

The standard library is written in PickleScript. Modules are imported by their
`std.*` path, which matches the file path: `std.text.regex` is
`stdlib/text/regex.pkl`.

```pkl
import * from std.fs
import { pathJoin, pathName } from std.fs
```

Modules that declare a class, struct, enum, or interface export the type name.
Modules that only declare functions export those functions.

## Core

| Module | Purpose |
| --- | --- |
| `std.io` | Standard output and standard error helpers. |
| `std.os` | Command-line arguments, process exit, and the working directory. |
| `std.fs` | Whole-file and stream I/O, plus POSIX-style path helpers. |
| `std.process` | Run subprocesses and capture their output. |
| `std.time` | Durations, monotonic instants, and UTC timestamps. |
| `std.thread` | Tasks, channels, mutexes, semaphores, atomics, and one-time setup. |

## Collections

| Module | Purpose |
| --- | --- |
| `std.collections.list` | List helpers for slicing, ranking, and queries. |
| `std.collections.set` | Set with unique keys. |
| `std.collections.multiset` | Multiset with per-key counts. |
| `std.collections.deque` | Double-ended queue. |
| `std.collections.stack` | Last-in, first-out stack. |
| `std.collections.queue` | First-in, first-out queue. |
| `std.collections.priorityqueue` | Priority queue. |
| `std.collections.orderedmap` | Insertion-ordered key/value map. |
| `std.collections.lru` | Fixed-capacity least-recently-used cache. |
| `std.collections.bitset` | Fixed-size bit set. |

## Text

| Module | Purpose |
| --- | --- |
| `std.text.stringbuilder` | Mutable string builder. |
| `std.text.format` | General string helpers: counting, repetition, padding, search, and hex. |
| `std.text.utf8` | UTF-8 encoding and decoding. |
| `std.text.unicode` | Unicode scalars, display widths, and case mapping. |
| `std.text.ascii` | ASCII byte classes and case conversion. |
| `std.text.casing` | Convert identifiers between snake, kebab, camel, Pascal, constant, and title case. |
| `std.text.pad` | Fixed-width padding and truncation. |
| `std.text.wrap` | Word wrapping. |
| `std.text.indent` | Line indentation. |
| `std.text.template` | `{name}` template expansion. |
| `std.text.html` | HTML escaping. |
| `std.text.slug` | URL slugs. |
| `std.text.rot` | ASCII Caesar and ROT shifts. |
| `std.text.common` | Common byte prefix and suffix helpers. |
| `std.text.duration` | Compact duration formatting. |
| `std.text.table` | Cell-accurate text tables. |
| `std.text.regex` | Regular expressions. |
| `std.text.words` | Word analysis. |
| `std.text.search` | Substring search and rewriting. |
| `std.text.diff` | Line diffing. |
| `std.text.lcs` | Longest common subsequence. |
| `std.text.levenshtein` | Levenshtein edit distance. |
| `std.text.hamming` | Hamming distance. |
| `std.text.dice` | Sorensen-Dice coefficient. |
| `std.text.ngram` | Byte n-gram extraction. |

## Encoding and data formats

| Module | Purpose |
| --- | --- |
| `std.encoding.base64` | Base64 encoding and decoding. |
| `std.encoding.base32` | Base32 encoding and decoding. |
| `std.encoding.base58` | Base58 encoding and decoding. |
| `std.encoding.base85` | Base85 encoding and decoding. |
| `std.encoding.hex` | Hexadecimal encoding and decoding. |
| `std.encoding.url` | URL percent-encoding and decoding. |
| `std.encoding.csv` | CSV parsing and writing. |
| `std.encoding.toml` | TOML subset parser and typed accessors. |
| `std.encoding.yaml` | YAML subset parser. |
| `std.encoding.xml` | XML escaping, entities, names, and markup helpers. |
| `std.json` | JSON value tree, parser, and serializer. |

## Math

| Module | Purpose |
| --- | --- |
| `std.math.basic` | Rounding, classification, gcd/lcm, and other scalar helpers. |
| `std.math.ipow` | Integer exponentiation. |
| `std.math.isqrt` | Integer square root. |
| `std.math.digits` | Digit operations. |
| `std.math.radix` | Base conversion. |
| `std.math.roman` | Roman numerals. |
| `std.math.fibonacci` | Fibonacci numbers. |
| `std.math.collatz` | Collatz sequences. |
| `std.math.combinatorics` | Factorials, permutations, and combinations. |
| `std.math.random` | Deterministic pseudo-random numbers. |
| `std.math.vector` | Vectors. |
| `std.math.matrix` | Matrices. |
| `std.math.geometry` | Planar points, vectors, segments, triangles, and polygons. |
| `std.math.complex` | Complex numbers. |
| `std.math.polynomial` | Polynomials. |
| `std.math.fraction` | Exact rational numbers. |
| `std.math.interpolation` | Interpolation, easing curves, and Bezier helpers. |
| `std.math.statistics` | Mean, variance, and related measures. |
| `std.math.prime` | Primality, sieving, and factorization. |

## Network and security

| Module | Purpose |
| --- | --- |
| `std.net` | Blocking TCP and UDP sockets, addresses, DNS, timeouts, and polling. |
| `std.net.http` | HTTP/1.1 client and server. |
| `std.net.websocket` | RFC 6455 WebSocket client and server. |
| `std.tls` | TLS connections. Windows uses the OS provider (Schannel); Linux uses the system `openssl` command line tool. |
| `std.crypto` | SHA-1, SHA-256, SHA-384, SHA-512, HMAC, HKDF, Ed25519 verification, constant-time comparison, raw-buffer wiping, and OS randomness. |

## Tooling

| Module | Purpose |
| --- | --- |
| `std.cli` | Long-option command-line parser. |
| `std.logging` | Leveled logger with in-memory records. |
| `std.test` | Test cases, hooks, and assertions. |

## Non-module files

`stdlib/text/ccm.pkl` and `stdlib/text/lexer.pkl` have no `module`
declaration and are not part of the importable API.
