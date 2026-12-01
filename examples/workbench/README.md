# Pickle Workbench

A persistent project ledger that doubles as an executable tour of PickleScript.
It is deliberately small enough to read in one sitting, but it touches every
corner of the language and the shipped standard library: classes and
interfaces, generics, enums with payloads, properties, pattern matching,
async/await, threads and channels, unsafe memory, JSON/TOML/YAML/XML/CSV,
hashing and codecs, files and processes, HTTP serialization, WebSocket framing,
and the package-manifest schema.

Everything runs offline. The HTTP and WebSocket sections build and serialize
real protocol bytes without opening a socket; TLS is the one area that needs a
live connection and is called out in the tour instead of faked.

## Quick start

From the release root (the directory that contains `pklc.exe`):

```text
pklc run examples/workbench/main.pkl seed
pklc run examples/workbench/main.pkl list
pklc run examples/workbench/main.pkl report
```

The default store is `.pickle/workbench.json`. Pass `--data <path>` before the
command to keep several ledgers:

```text
pklc run examples/workbench/main.pkl --data .pickle/demo.json seed
pklc run examples/workbench/main.pkl --data .pickle/demo.json add "Ship 1.0" high 120
```

## Commands

| Command | What it does |
| --- | --- |
| `seed` | Write the six-item sample ledger. |
| `add <title> [priority] [estimate]` | Add an item (`low`, `normal`, `high`, `critical`). |
| `list [query]` | List items, optionally filtered by title, notes, or tag. |
| `start <id>` | Move an item to `doing`. |
| `done <id>` | Finish an item. |
| `tag <id> <tag>` | Add a tag. |
| `report` | Full report: summary, statistics, tags, digest, and CSV preview. |
| `digest` | Short text digest. |
| `export <file.csv>` | Export the ledger as CSV. |
| `import <file.csv>` | Replace the ledger from a workbench CSV. |
| `language` | Language tour (types, classes, enums, matching, async, threads, unsafe). |
| `collections` | Lists, maps, sets, deques, queues, stacks, priority queues, ordered maps, multisets, bitsets, LRU. |
| `text` | ASCII, casing, similarity, indentation, n-grams, padding, ROT, search, tables, Unicode, words, wrapping, slugs, diffs, templates, durations, HTML, formatting, regex. |
| `data` | JSON, TOML, YAML, XML, and CSV round-trips. |
| `manifest` | Parse `picklescript.toml` the way the package manager does. |
| `codec <text>` | Base64/32/58/85, hex, URL, query strings, SHA-1, SHA-256, HMAC. |
| `calc <n> [n...]` | Sum, mean, median, standard deviation, min, and max. |
| `threads` | Atomics, mutexes, and channels. |
| `demo` | Every tour and showcase in a stable order. |
| `selftest` | In-app assertions that fail the process on a regression. |
| `help` | Usage. |

## Tests

The suite lives in `workbench_test.pkl` and uses the same `test fn` /
`expect(...)` harness as the compiler's own tests:

```text
pklc test examples/workbench
```

It covers the domain model, JSON persistence, CSV import/export, the structured
data parsers, collections, the language tour, the text tour, the systems tour,
and the showcase functions. Tests that touch the filesystem use
`.pickle/workbench-test-*` paths and clean up after themselves.

## Package manager

`examples/workbench/picklescript.toml` is a complete manifest:

- `[package]` carries the name, version, and repository.
- `[paths]` sets `packages`, `cache`, and `registry` locations.
- `[registry] default` points at `https://picklescript.dpdns.org/api`.
- `[dependencies]` pins three sample packages.

The app's `manifest` command reads `examples/workbench/picklescript.toml` when
it is present (falling back to an embedded copy) and parses it with
`std.encoding.toml`. The real package manager reads the same file:

```text
pklc list
```

`pklc list` reports the empty install state until `pklc install` resolves the
dependencies. `pklc info pickle/json` queries the registry when the network is
available.

The repository-submission publishing flow and the full registry client are
part of `pklc`; the workbench only demonstrates the manifest contract.

## Layout

| File | Contents |
| --- | --- |
| `main.pkl` | Argument parsing and command dispatch. |
| `model.pkl` | `WorkItem`, `Epic`, `Backlog`, enums, interfaces, generics, aliases. |
| `store.pkl` | JSON serialization and the seeded sample ledger. |
| `analysis.pkl` | Tables, statistics, digests, CSV import/export. |
| `language.pkl` | The dense language tour. |
| `collections.pkl` | Every collection type in `std.collections`. |
| `text.pkl` | The text modules. |
| `data.pkl` | JSON, TOML, YAML, XML, CSV, and the manifest reader. |
| `system.pkl` | Files, processes, logging, CLI parsing, time, addresses, HTTP, WebSocket, crypto. |
| `showcase.pkl` | Math, codecs, HTTP, threads, files, processes, time. |
| `workbench_test.pkl` | The test suite. |

## Notes

- Module names use the `workbench.*` prefix, so the app works from the
  repository root and from an extracted release directory.
- The app never reads the network. `randomBytes` is the only nondeterministic
  input in the demo output.
- Paths in examples use forward slashes on every target; the code itself uses
  `std.fs.pathJoin` so it stays portable.
