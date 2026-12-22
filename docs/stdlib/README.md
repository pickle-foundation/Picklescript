# Standard library

The standard library is imported with `std.*` module paths. Each page lists the public declarations with their signatures. Modules with a runnable example show its output; the examples were compiled and run with the Windows x64 compiler.

Declarations that carry a source doc comment are listed with a description. Members without one are listed by signature under `Additional signatures`.

| Area | Modules |
| --- | --- |
| [Core runtime](core.md) | [`std.io`](core.md#std-io), [`std.os`](core.md#std-os), [`std.fs`](core.md#std-fs), [`std.process`](core.md#std-process), [`std.time`](core.md#std-time) |
| [Collections](collections.md) | [`std.collections.list`](collections.md#std-collections-list), [`std.collections.set`](collections.md#std-collections-set), [`std.collections.multiset`](collections.md#std-collections-multiset), [`std.collections.deque`](collections.md#std-collections-deque), [`std.collections.stack`](collections.md#std-collections-stack), [`std.collections.queue`](collections.md#std-collections-queue), [`std.collections.priorityqueue`](collections.md#std-collections-priorityqueue), [`std.collections.orderedmap`](collections.md#std-collections-orderedmap), [`std.collections.lru`](collections.md#std-collections-lru), [`std.collections.bitset`](collections.md#std-collections-bitset) |
| [Text: strings, formatting, and Unicode](text-strings.md) | [`std.text.stringbuilder`](text-strings.md#std-text-stringbuilder), [`std.text.format`](text-strings.md#std-text-format), [`std.text.utf8`](text-strings.md#std-text-utf8), [`std.text.unicode`](text-strings.md#std-text-unicode), [`std.text.ascii`](text-strings.md#std-text-ascii), [`std.text.casing`](text-strings.md#std-text-casing), [`std.text.pad`](text-strings.md#std-text-pad), [`std.text.wrap`](text-strings.md#std-text-wrap), [`std.text.indent`](text-strings.md#std-text-indent), [`std.text.template`](text-strings.md#std-text-template), [`std.text.html`](text-strings.md#std-text-html), [`std.text.slug`](text-strings.md#std-text-slug), [`std.text.rot`](text-strings.md#std-text-rot), [`std.text.common`](text-strings.md#std-text-common), [`std.text.duration`](text-strings.md#std-text-duration), [`std.text.table`](text-strings.md#std-text-table) |
| [Text: search and analysis](text-analysis.md) | [`std.text.regex`](text-analysis.md#std-text-regex), [`std.text.words`](text-analysis.md#std-text-words), [`std.text.search`](text-analysis.md#std-text-search), [`std.text.diff`](text-analysis.md#std-text-diff), [`std.text.lcs`](text-analysis.md#std-text-lcs), [`std.text.levenshtein`](text-analysis.md#std-text-levenshtein), [`std.text.hamming`](text-analysis.md#std-text-hamming), [`std.text.dice`](text-analysis.md#std-text-dice), [`std.text.ngram`](text-analysis.md#std-text-ngram) |
| [Encoding and configuration formats](encoding.md) | [`std.encoding.base64`](encoding.md#std-encoding-base64), [`std.encoding.base32`](encoding.md#std-encoding-base32), [`std.encoding.base58`](encoding.md#std-encoding-base58), [`std.encoding.base85`](encoding.md#std-encoding-base85), [`std.encoding.hex`](encoding.md#std-encoding-hex), [`std.encoding.url`](encoding.md#std-encoding-url), [`std.encoding.csv`](encoding.md#std-encoding-csv), [`std.encoding.toml`](encoding.md#std-encoding-toml), [`std.encoding.yaml`](encoding.md#std-encoding-yaml), [`std.encoding.xml`](encoding.md#std-encoding-xml) |
| [JSON](json.md) | [`std.json`](json.md#std-json) |
| [Math: integers and number theory](math-basic.md) | [`std.math.basic`](math-basic.md#std-math-basic), [`std.math.ipow`](math-basic.md#std-math-ipow), [`std.math.isqrt`](math-basic.md#std-math-isqrt), [`std.math.digits`](math-basic.md#std-math-digits), [`std.math.radix`](math-basic.md#std-math-radix), [`std.math.roman`](math-basic.md#std-math-roman), [`std.math.fibonacci`](math-basic.md#std-math-fibonacci), [`std.math.collatz`](math-basic.md#std-math-collatz), [`std.math.combinatorics`](math-basic.md#std-math-combinatorics), [`std.math.random`](math-basic.md#std-math-random) |
| [Math: vectors, geometry, and exact values](math-linear.md) | [`std.math.vector`](math-linear.md#std-math-vector), [`std.math.matrix`](math-linear.md#std-math-matrix), [`std.math.geometry`](math-linear.md#std-math-geometry), [`std.math.complex`](math-linear.md#std-math-complex), [`std.math.polynomial`](math-linear.md#std-math-polynomial), [`std.math.fraction`](math-linear.md#std-math-fraction), [`std.math.interpolation`](math-linear.md#std-math-interpolation), [`std.math.statistics`](math-linear.md#std-math-statistics), [`std.math.prime`](math-linear.md#std-math-prime) |
| [Networking](net.md) | [`std.net`](net.md#std-net) |
| [HTTP](http.md) | [`std.net.http`](http.md#std-net-http) |
| [WebSocket](websocket.md) | [`std.net.websocket`](websocket.md#std-net-websocket) |
| [TLS](tls.md) | [`std.tls`](tls.md#std-tls) |
| [Cryptography](crypto.md) | [`std.crypto`](crypto.md#std-crypto) |
| [Concurrency](concurrency.md) | [`std.thread`](concurrency.md#std-thread) |
| [Testing support](testing.md) | [`std.test`](testing.md#std-test) |
| [Command-line tools and logging](cli.md) | [`std.cli`](cli.md#std-cli), [`std.logging`](cli.md#std-logging) |

## Importing

Import everything a module exports, or pick names:

```pkl
import * from std.fs
import { pathJoin, pathName } from std.fs
```

Modules that declare a class, struct, enum, or interface export the type name. Modules that only declare functions export those functions. See [Modules](../language/modules.md) for the full import rules.

## Excluded files

`stdlib/text/ccm.pkl` is a scratch file and `stdlib/text/lexer.pkl` is a legacy file without a `module` declaration. Neither is importable and neither is covered here.
