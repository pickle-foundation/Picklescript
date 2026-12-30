# Changelog

All notable changes to PickleScript are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Shared value equality and hashing for composites: `==` and `!=` compare lists, maps, tuples, options, enums and structs structurally, recursing through nested values, while classes and interfaces compare by identity. Structs keep reference aliasing on assignment until the copy model lands.
- `opt == none`, `opt != none` and `none == none` work on options; `some` payloads compare structurally.
- Map keys use the shared `pickle_value_eq`/`pickle_value_hash` contract: class keys match by identity, struct keys structurally, and float keys follow IEEE 754 (`-0.0` equals `0.0`, NaN never matches).

### Changed

- `contains`, `indexOf`, `distinct`, `dedup` and unions use the same structural equality as `==`.
- Boxed float keys normalize `-0.0` and NaN hashing; classes and interfaces no longer match map keys by field contents.

## [0.4.3] - 2026-12-29

### Added

- `in` accepts ranges on the right: `x in 0..10` and `x in 0..=9` test integer membership, with range construction binding tighter than `in`.
- Match patterns support integer ranges such as `case 0..=3` and `case 4..9`, including negative bounds.
- `try` works as an expression: a `try`/`catch` body and handler produce a value in a `let`, argument, or return position, and a `try`/`finally` expression keeps the body value.
- Closure mutation is documented as a permanent limitation in the functions guide; captured locals stay by-value and mutation goes through a captured object.
- Rest parameters (`...name: T`) collect trailing arguments into a `List<T>`. They work on functions, methods, constructors and generic functions, cannot be exported across the C ABI, and reject invalid placements and lambdas.
- Named arguments work on builtins using their documented parameter names, and on function values whose origin is known (lambdas and named declarations); default arguments work on those function values too.
- `#[deprecated]` on functions, methods, constructors, types, constants and fields prints `warning[W0400]` with an optional message and `since:` note; a deprecated declaration does not warn about its own deprecated calls, and `--deny-deprecated` promotes these warnings to errors on every compile command.
- The public registry at `https://picklescript.xyz/api` now signs metadata responses and serves signed package archives with `pickle-manifest.json`, and publishes its current key at `/api/registry/key`, so pinned registry keys and rotation work end to end.

### Fixed

- `pklc new` writes a valid two-segment `your-vendor/<name>` placeholder package name and pins the default registry public key, so a fresh project can install signed packages without editing the manifest first.
- Signed package installs without a pinned registry key fail with an actionable message naming the package, version, and key endpoint instead of a bare verification error.
- A failed package archive download reports the package name, version, HTTP status, and URL instead of a bare HTTP status.
- Registry admins can mark and unmark packages as verified from the package list and details page, so the public Verified only filter has packages to show. Approving a package manually clears an open Suspicious or Manual Review verdict by marking the package reviewed until a rescan, and the public package page no longer describes a manually reviewed package as suspended.

## [0.4.2] - 2026-12-26

### Added

- `std.crypto.ed25519Verify` performs pure-Pickle RFC 8032 Ed25519 signature verification with strict length, canonical encoding, and scalar range checks. `tools/parity/ed25519_diff.py` validates valid, tampered, malformed, and fuzzed signatures against OpenSSL, and `tools/release/sign_package.py` keeps private-key signing in release tooling.
- Signed registry metadata: `[registry] public_keys` pins Ed25519 keys, metadata responses must carry valid `X-Pickle-Signature` and `X-Pickle-Key-Id` headers, and version objects carry signed manifests. Multiple pinned keys provide a rotation overlap window.
- Package archives carry a signed `pickle-manifest.json` and raw `pickle-manifest.sig`. Install verifies the signature, every listed file hash, and rejects unlisted files, manifest identity mismatches, and invalid lockfile references.
- `pklc verify <path>` verifies release manifests, package manifests, archives, and directories offline, and `pklc verify --installed <vendor/package>` verifies an installed package against the lockfile and pinned keys.
- Lockfile version 2 records `manifest_sha256`, `signature`, and `signature_key` alongside archive integrity and `stdlib_abi`. Version 1 lockfiles still parse and are rewritten by `pklc update`.
- Release provenance records the compiler version, build flags, and any `.pki` or `.h` sidecar hashes. The release evidence run packs two clean trees with different timestamps and requires identical archive hashes.

## [0.4.1] - 2026-12-26

### Added

- `std.crypto` streaming hash classes `Sha1`, `Sha256`, `Sha384`, `Sha512`
  and streaming HMAC classes `HmacSha256`, `HmacSha384`, `HmacSha512`, each
  with `update` and a repeatable `finish`, alongside the one-shot functions.
- SHA-384 and SHA-512 digests and HMAC-SHA384 and HMAC-SHA512. SHA-1 remains
  available for compatibility protocols such as the WebSocket handshake.
- HKDF-SHA256 and HKDF-SHA512 extract, expand, and combined functions with
  RFC 5869 output length caps.
- `secureZero` for best-effort wiping of raw buffers with a barrier, and
  `constantTimeEquals` for equal-length MAC and token comparison.
- `randomBytes` caps a single request at 16 MiB (`MAX_RANDOM_BYTES`), returns
  none for negative or oversized requests, and wipes its raw staging buffer
  before freeing it.
- `tools/parity/crypto_diff.py`, a differential and fuzz validation harness
  that compares `std.crypto` against Python hashlib, hmac, and an RFC 5869
  HKDF reference across official vectors, empty, one-byte, block-boundary and
  multi-megabyte inputs, every chunk split of small inputs, randomized lengths
  and chunk sequences, and robustness checks.
- `pklc clean --cache` removes only the test harness cache and lowering cache,
  leaving recorded failures and built executables alone.

### Changed

- Persisted lowering cache keys and test harness tags use a versioned
  truncated SHA-256 (`v2-` plus 128 bits) instead of 32-bit FNV-1a. The full
  fingerprint in each lowering cache entry header remains authoritative, and
  legacy entries are treated as misses until cleaned. In-memory runtime map
  tables keep FNV.
- Lowering cache writes go through a same-directory temporary file and atomic
  rename, so concurrent readers see either the old entry or the new one, never
  a partial write.
- `pklc clean` accepts `--dry-run` to list paths before removing them and
  `--cache` to remove only cache directories.

## [0.4.0] - 2026-12-23

### Added

- The runtime and standard library are embedded in release compilers as a
  verified image rather than extracted from source. The image carries parsed
  modules and line tables, is checked against its SHA-256 before parsing, and
  validates format version, stdlib ABI, compiler version range, module paths,
  section bounds, and AST data before use. Corrupt or incompatible images fail
  closed with a diagnostic.
- `STDLIB_ABI_VERSION` is part of the compiler version metadata. Package
  lockfiles record `stdlib_abi` per entry, and an entry recorded for another
  ABI is rejected with an error naming the package and both ABI versions.
- Diagnostics for modules loaded from the embedded image report the module
  path, line, and column without a source line or caret.
- `pklc image -o <path> [dir]` builds the internal stdlib image for release
  tooling.
- `PKL_STDLIB_SOURCE=1` makes a release compiler resolve `runtime.*` and
  `std.*` from source files for standard library work.
- `pklc doctor` and `pklc jar` report the embedded image hash, format version,
  stdlib ABI, and module count. A source build reports no image.
- `pklc jar` reports live diagnostics instead of a fixed banner: compiler
  version and host, default target, image seal and hash, source and project
  locations, the cached test harness count and size, the pinned seed, the
  last recorded error, and the compiler ABI metadata.

### Changed

- Release builds append one stdlib image to each host compiler. The image is
  target-independent and serves Windows x64, Linux x86-64, Linux AArch64, and
  Linux riscv64.
- `pklc` no longer writes runtime or standard library files to the install
  directory or a cache at startup; release builds use the embedded image in
  place.

### Removed

- The embedded `PKLSRCB1` source bundle, its `PKLSRC01` footer,
  `SRC_BUNDLE_SHA`, first-run source extraction, and the extraction cache.
  `tools/release/pklc_image.ps1` replaces the source bundle packer.

## [0.3.2] - 2026-12-15

### Fixed

- Float literals accept `_` digit separators: `1_000.25` is 1000.25. Before,
  a literal with a separator produced 0.
- An explicit `-> ()` return type is an ordinary unit function. A bare
  `return`, a `return` of a unit call, and calling a unit function all lower
  and run, including when the call is inlined.
- `none` is accepted as a default argument or initializer for a `*T`
  parameter. Before, a pointer parameter with a `none` default reported a
  spurious `*int` mismatch.
- Reading a local declared without an initializer before every path assigns
  it is now a check error, E0356. The analysis follows `if`/`else`, `match`
  arms without a guard, `try`, and loops. An assignment inside a loop body is
  not definite, and a `match` proves one only when an arm without a guard
  matches every value.
- A local declared with a scalar annotation and no initializer, such as
  `var x: int`, keeps its scalar representation. Before, the slot was typed
  as a boxed pointer and `str(x)` printed the box address instead of the
  assigned value.
- A `match` arm that names a type, such as `case Dog ->` on a union, is
  rejected with E0364 and a pointer to `is` and `as`/`as?`. Before, the arm
  bound every value, so the first such arm always won.
- Rest parameters are rejected at parse time with
  `rest parameters (...) are not supported yet` instead of failing in the
  emitter.
- A struct `constructor` or `init` block is rejected at check time with
  `structs do not support constructors` or ``structs do not support `init`
  blocks``. Before, codegen reported `no inferred type available for this
  expression`.
- `x == none` is reported as a comparison with `none` plus the supported
  option tests, a raw pointer gets its own wording, and `some(x)` in
  expression position is reported as pattern-only syntax plus the typed `let`
  form.
- `pklc test` names the harness path when a harness cannot be spawned or
  reaped. The harness cache key includes a hash of the full test path, so two
  test files with the same basename no longer share an entry.
- `pklc jar` writes the same UTF-8 bytes when standard output is redirected,
  a pipe, or a file under a different console code page. The limitation row
  is removed.

### Changed

- `documentation/language/limitations.md` drops the rows fixed in this
  release and records the remaining behavior, including that `run_spawn` is
  not ported on Linux, where `run_cmd` remains the supported capture path.
- `tests/README.md` notes that the process test drives `cmd.exe` and is
  Windows-only.

## [0.3.1] - 2026-12-14

### Added

- The host surface covers the process environment and the filesystem.
  `std.os` gains `env`, `envAll`, `homeDir`, `tempDir`, `hostname`,
  `platformName`, `platformArch`, `cpuCount` and `pageSize`. Windows reads the
  process environment block and the `COMPUTERNAME`/`NUMBER_OF_PROCESSORS`
  variables; Linux reads `getenv`, `/proc/sys/kernel/hostname`,
  `/proc/stat` and the `AT_PAGESZ` entry of the ELF auxiliary vector. There is
  no setter: a child process gets its own environment through
  `std.process.Proc.withEnv`. Environment names are case-insensitive on
  Windows as the host defines them.
- `std.io` gains `stdinStream`, `readLine` and `readAll`, and the
  `stdin_stream()` builtin returns a stream over one shared buffered reader,
  so a line helper cannot swallow bytes the next read needs. `readLine`
  returns `none` at end of input and treats an empty line as `some("")`.
- `std.fs` gains metadata (`stat`, with size, permission bits, kind, modified
  time and a symlink flag), permission changes, atomic `replaceFile`,
  recursive `createAll` and `removeAll`, symlink creation and reading,
  `createTempFile` and `createTempDir`, advisory whole-file locks through
  `FileLock`, `File.openWrite` and `File.openAppend` streams, and matching
  methods on `File`, `Dir` and `Path`. Failures still return `none` or
  `false`. Windows has no permission bits, so `stat` synthesizes them from the
  read-only attribute and `setPermissions` maps the owner-write bit back to
  it; creating a symlink there needs developer mode or
  SeCreateSymbolicLinkPrivilege and returns `false` without it.
- Library builds now write the files a host needs to link without guessing.
  Every `--dll` or `--so` build writes `<artifact>.pki`, `<artifact>.h`,
  `<artifact>.pc` and `<artifact-stem>-config.cmake` beside the library, and a
  DLL build also writes `<artifact>.def` with `pickle_init` and every exported
  name. The `.pc` file works with `pkg-config`; the CMake config defines an
  imported target named after the artifact stem and finds a MinGW or MSVC
  import library beside the DLL. ELF shared objects now carry a section header
  table, so GNU `ld` accepts them as link input and a C or C++ host links the
  library directly instead of resolving every symbol at run time. The
  `examples/host` directory holds C, C++ and Python hosts for the four
  boundary cases.
- `pklc build --dll --shared-runtime` on Windows and
  `pklc build --so --shared-runtime` on Linux x86-64, AArch64 and riscv64 write
  the runtime artifact beside a library and link the library against it, so the
  library carries only its own code. The artifacts are `pickle_runtime.dll` and
  `libpickle_runtime.so`. Both images are lowered from one emitted module, which
  keeps class ids, string ids and other compile-time constants identical.
  Runtime bodies in the library become jump stubs through the import table, and
  the runtime artifact exports every body the library imports. The runtime
  artifact has no `pickle_init`; the library's `pickle_init` runs the runtime
  body first, then registers classes and static initializers. The Linux library
  records `$ORIGIN` as its run path, so `dlopen` finds the runtime artifact in
  the same directory. One runtime artifact serves one library in this release.
- A shared-runtime library checks the runtime artifact's ABI level in
  `pickle_init`. The runtime artifact answers `pkl_runtime_abi` with the level
  it was built at, `runtime.abi_runtime.RUNTIME_ABI_VERSION`, and the library
  compares that answer with its own copy before any module setup runs. A
  library paired with a runtime artifact from a different release prints one
  line to stderr and exits 1 instead of reaching an incompatible body through
  the import table. New test `tests/runtime/abi_runtime_test.pkl` and a
  structural check in `tests/compiler/shared_runtime_test.pkl`.
- `pklc check --json` and `pklc build --json` print one JSON object per
  diagnostic, one per line, with a schema version, severity, code, resolved
  path, 1-based line and column, message, notes and suggestions. Warnings are
  included. Progress text is suppressed so stdout is a parseable stream, and
  the human renderer is unchanged when the flag is absent.
- `pklc doctor` prints the version, the binary target, the supported build
  targets, the bundle hash or `none (source build)`, where the sources resolve
  from, the cache and project directories, the checkout's seed pin when there
  is one, and the last build or check failure. A failure is recorded only
  inside a project that has `picklescript.toml`, so a check in a scratch
  directory leaves nothing behind. `pklc clean [--dry-run]` removes the test
  harness cache, the IR cache, the recorded failure and the executables a plain
  build leaves beside their sources.
- `pklc new <name>` writes a `picklescript.toml` beside `main.pkl` with the
  project name and version, so the package commands that look for the nearest
  manifest work on a fresh project instead of telling the user to run
  `pklc new`.
- `pklc test` collects `*_win.pkl` fixtures together with the portable
  `*_test.pkl` files when the compiler targets Windows. A POSIX compiler
  reports the Windows-only fixtures as skipped, and naming one of them
  explicitly on POSIX reports it as skipped too. Previously a directory run
  silently ignored the suffix and the battery had to add those files by hand.

- `HttpServer.idleTimeoutMs` and `setIdleTimeout` bound the wait for the next
  request on a kept-alive connection. `serveOnceDetached` falls back to a
  finite 30 second bound, so a quiet peer cannot pin its task.
  `serveOnceTimeout` now documents that it bounds accept only, a handler's
  `response.closeAfter` ends keep-alive on its own, and an idle read timeout
  closes the connection without setting `lastError()`.

- A class or struct with an instance `handle` method converts to a matching
  function type with `as`. The cast binds the receiver into a closure object,
  the same value a method reference produces, so an object can sit in a
  `List<Handler>` next to lambdas. The checker admits the cast only when the
  method's parameters and return type agree with the target function type.
  Assigning the object directly is still a type mismatch; the diagnostic
  points at the explicit `as`.

- Calls to user-defined functions, methods, static methods, constructors and
  generic functions accept named arguments:
  `connect(host: "example.com", tls: true)`. Positional arguments come first,
  a named call may skip a defaulted parameter, and the named arguments may be
  written in any order. An unknown name, a repeated name, a positional
  argument after a named one, a named rest parameter and a named argument
  combined with a spread are rejected with a note. Builtins, function values
  and enum variants stay positional.

- Compiler diagnostics print `file:line:col`, the source line, and a caret
  under the span, instead of a code and message with no location. The sink
  keeps a source map keyed by the lexer base the loader gives each parsed
  file, so an error inside an imported module resolves to that module rather
  than to the root file.
- Release archives are reproducible. `tools\release\release_package.ps1`
  writes the zip itself: entries are sorted by archive path, every file
  carries one fixed timestamp taken from `SOURCE_DATE_EPOCH`, and executable
  members are marked 0755. The manifest takes its `generated-utc` line from
  the same epoch, so two clean builds of a release tree produce the same zip
  hash.
- Every release tree carries the Ed25519 public key beside `SHA256SUMS.txt`,
  and `SHA256SUMS.txt.sig` when the release key is given. The signature covers
  the checksum manifest, and the manifest covers `PROVENANCE.txt` and every
  shipped file, so a host verifies the archive with `openssl pkeyutl -verify`
  and `sha256sum -c` without downloading anything else.

### Fixed

- A `finally` body that allocates or runs a nested `try` no longer sees the
  throw still travelling out of the `try` as its own. The in-flight payload
  is suspended into a managed slot for the duration of the body and
  re-published when the body completes, unless the body throws something
  newer. A nested `try`/`catch` no longer catches the outer throw, and an
  allocation inside the `finally` no longer returns null. A `return`,
  `break` or `continue` inside the `finally` still lets the in-flight throw
  win, as before.
- Argument-count errors name the callee: `call to \`parseSource\` expects 3
  argument(s), found 2`, with the declared parameter names in the note when
  the checker has them. Previously the error reported only the counts.
- A test harness failure prints the same `file:line:col` block and caret as
  `pklc check` instead of `P:diag <message> span=(start,end)`. The synthesized
  harness is registered as `<test> (harness)`, so a diagnostic in the wrapper
  does not point at the test file with harness line numbers.
- Cross-building `pklc` for Linux now succeeds. The POSIX host module read
  the working directory without importing `currentDir`, so a Linux, AArch64
  or riscv64 build of the driver failed with `use of undeclared name
  currentDir`. The import is explicit and the cross-built driver compiles.
- An `#[extern]` declaration that names a narrow return width (`u8`, `u16`,
  `u32`, `i8`, `i16`, `i32`, `bool`) now builds. The narrowing step wrote the
  mask result back into the temp that already held the call result, so MIR
  verification rejected the whole program with `is defined more than once`.
  Each narrowing step now writes a fresh temp, and the returned temp is the
  masked one.
- A float value copied through a temporary keeps its value on AArch64. The
  selector lowered every copy through an integer register, so a float
  destination the allocator had placed in a float register was written to its
  frame home while later float uses read the register. A small float-returning
  function came back as zero, and `(-2.0) ** 0.5` returned zero instead of NaN.

- `pklc build --shared-runtime` keeps going instead of spinning forever. The
  option parser set the flag but did not advance past the argument, so the
  build loop never reached the source. The shared-runtime test now parses a
  full command line.

- A Linux build reports compiler diagnostics with the normal error block and
  source caret instead of the old `DIAG <message> span=(start,end)` debug dump.

- The release driver builds and runs on every supported host. `cli/pklc.pkl`
  read the console through `WriteConsoleW`, the environment through
  `GetEnvironmentStringsW` and its own path through `GetModuleFileNameW`, so a
  Linux build of the driver failed to link with six unresolved Win32 symbols.
  Console output now goes through `runtime.io.abi_stdio`, environment lookups
  through `cli.host.env` and the self path through the platform-selected
  `cli.host.host`, which also owns the path separator. `pklc` reports its own
  target in `help` (`win64`, `linux-x64`, `linux-arm64`, `linux-riscv64`).
  A driver cross-built for Linux x86-64, AArch64 and riscv64 prints the same
  help body, `mir --dump` and `lir --dump --target win` as the Windows driver,
  and a Linux build cross-builds a PE that runs on Windows.

- A Linux build marks its executable. `write_file` creates 0666 less the
  umask, so a freshly linked ELF could not be executed; `build` and `run` now
  set 0755 on the image they just wrote. `run` on a POSIX host links and runs
  the ELF instead of trying to exec a COFF/PE image, and the test lane uses the
  same helper, which also covers riscv64 (`fchmodat`, not a per-arch syscall
  number).

- A `try` with only a `finally` no longer fails MIR verification inside a unit
  function. The tail was treated as the block's value and returned, so a
  function declared `-> unit` returned an `int64` temp. A unit function runs
  the block for effect and closes with an empty return; a `try` that is the
  last statement but followed by a tail expression still emits that
  expression. New test `tests/compiler/try_finally_test.pkl`.

- An import list may span lines and may end with a trailing comma. The
  parser skipped newlines only after a comma, so `import {` followed by a
  newline reported `expected identifier for import path, found end of line`,
  and a list ending `{ a, b, }` reported the same at the closing brace.

- A list literal with an annotated element type checks every entry against
  that type instead of inferring a container from its first entry. Two
  implementors of one interface or subclasses of one base class now widen:
  `let nodes: List<Node> = [A(), B()]` builds. Before, the second entry
  reported `type mismatch in array element: expected A, found B`. An
  unannotated literal still takes its type from the first entry.

- A keyword used as a name reports the word instead of `?`. `fn match(...)`
  said `expected a function name, found `?`` because `describeTok` had no case
  for keyword tokens. The message now says `found reserved word `match`` and
  a note explains that a keyword cannot be a name. The expected side of a
  parse error prints keyword spellings too, so a missing `from` says
  `expected `from``. A malformed class member no longer discards the class:
  the parser skips just that member and keeps the rest, instead of resyncing
  at the class's closing brace and reparsing its other methods as top-level
  functions.
- Diagnostics print one separator style per path. A Windows root kept its
  backslashes while imported modules were joined with `/`, so a header showed
  `C:\Users\...\Temp/opencode/helper.pkl`. The renderer now normalizes a path
  that already contains a backslash to backslashes; other paths keep `/`.
- The `std.fs` path helpers (`pathName`, `pathDir`, `pathJoin`,
  `pathNormalize`, `pathAbsolute`) and `Dir.list` accept both `/` and `\` and
  return `/`. A native Windows path from `Dir.list` can be passed straight back
  into any helper, and a drive prefix such as `C:` is treated as a root that
  `..` does not pop.
- A finished task's heap returns to the shared allocation buckets. A spawned
  thread now reuses spans released by any thread, and its unused chunk tail is
  released when its body returns, so a spawn-per-request server grows by its
  live set instead of by every byte it has ever allocated. New test
  `tests/runtime/abi_threads_test.pkl` case
  `a_finished_task_heap_is_reused_by_the_next_task`.

- A `match` arm body may be a bare `return`, `break` or `continue`. The
  parser wraps the statement in the same block an arm already accepts, so
  `case Shape.Circle(r) -> return r * 2` means what
  `case Shape.Circle(r) -> { return r * 2 }` means. Before, the parser
  expected an expression and reported `expected an expression, found ?` at
  the keyword.

- A lambda may call a method on `this`, or read a field through it. The
  capture walk recorded every `this` token as a write, so
  `fn () { this.bump() }` was rejected with the assignment-inside-a-lambda
  error at a call that assigns nothing, and the lambda was never registered
  for lowering. `this` is a read in the write pass now, so the receiver is
  captured by value like any other enclosing binding.

- An `if` used as a statement no longer requires its branches to produce the
  same type. The branch values are discarded, so each block is checked on its
  own, and the same holds for an `if` that is the last expression of a unit
  function. An `if` used as a value still merges the branch types and reports
  the mismatch. New test `tests/compiler/if_stmt_type_test.pkl`.

- A method read through an interface-typed receiver can be used as a function
  value. `g.greet` binds the receiver into a closure and dispatches on the
  receiver's runtime class, so every implementing class contributes its own
  method and a subclass override is honored. The value can be passed to a
  higher-order function, stored in a variable, or taken from an expression
  receiver. New test `tests/pickle/iface_fnvalue_test.pkl`.

- `m.set(k, v)` on a map now suggests the language spelling `m[k] = v`
  instead of only reporting a missing member. `unwrapOr` on a value that is
  not an `Option` names the inferred concrete type and suggests annotating the
  local as `T?` or checking it with `if (let some(v) = ...)`.
  `tests/compiler/check_test.pkl` covers both notes.

- An unannotated module `const` or top-level `var`, class constant, or class
  field now takes its type from its initializer. Literals, identifiers,
  arithmetic, comparisons, bitwise operators, unary operators, casts,
  constructor calls, enum variants, and array, map, and tuple literals all
  infer. A fixpoint over the pending declarations resolves forward references,
  so `const SUM = 2 + 1` and `const TOTAL = SUM + 1` build without an
  annotation, and a class constant may name a sibling declared below it.
  Shapes the resolver cannot type keep the old behavior and still report at
  the use site.
- A function-value call that throws inside `try` now reaches the `catch`
  instead of crashing the process. The pending-throw check was only emitted
  after a direct call, where the callee is known. Every `callind` site now
  checks too: pass 1 marks the enclosing body as a possible source because an
  indirect callee cannot be named, and pass 2 branches to the innermost
  `catch` or leaves the function when the flag is set. New test
  `tests/compiler/indirect_throw_test.pkl`.

- An empty interpolation such as `"{}"` reports
  ``empty interpolation; use `{{` and `}}` for literal braces`` at the closing
  brace. The lexer used to place its synthetic end token one character past
  the brace, so the parser reported `expected an expression, found end of
  file` with a caret in the wrong column.

- `--target linux-riscv64` directory listings. The riscv64 syscall table had
  AArch64's `O_DIRECTORY` (`0x4000`) and `O_NOFOLLOW` (`0x8000`) copied into
  it. On riscv64 `0x4000` is `O_DIRECT` and `0x8000` is unrelated, so every
  `open(..., O_DIRECTORY)` asked the kernel for unbuffered direct I/O,
  `opendir` failed with `EINVAL`, and `list_dir` answered `none`. riscv64
  follows asm-generic like x86-64, so the bits are `0x10000` and `0x20000`.
  A riscv64 host compiler could not scan the runtime and stdlib directories,
  so it could not build anything. New portable regression test:
  `tests/runtime/abi_fs_dirent_test.pkl`.

### Removed

- The frozen Rust compiler oracles are gone. The battery compares against the
  frozen behaviour goldens in `tools/goldens/golden.zip`, and the capture step
  rebuilds them from the seed-built `cli/pklc.pkl`, so no gate or capture step
  needs a Rust toolchain, `target\debug\pickle-cli.exe` or the legacy oracle
  bundle. The legacy `cli/main.pkl` parity target, its helper drivers, the
  attic probes and the parity scripts that only wrapped the oracle are removed
  with it. The `tests/stderrstream` fixture went with the script that drove
  it, and the selfhost bootstrap now starts from the committed pickle seed
  only.
- The migration-only tooling is gone with the migration. The sovereign
  selflink and build+run proofs, the `cli/selflink.pkl` runtime probe, the
  extern-surface audit, the raw capture helper, the selfhost fixed-point gate,
  the uncaught crash-stanza gate and the one-off probe runners were
  development scaffolding for a Rust runtime that no longer exists, and
  nothing in the build, battery or release flow needs them. The full battery
  is shorter for it.
- `PKL_X64_REGALLOC=0` and `PKL_A64_REGALLOC=0` are gone. The memory-only
  placement was a rollback for the register allocator while it settled; both
  backends always use register homes now. The test-only lowering forms still
  pin either placement, and `pklc lir --dump` always shows the allocated
  plan.
- The unused `parseSource`, `resolveSource` and `checkSource` helpers in
  `cli/pklc.pkl` are removed. They duplicated frontend work, were called by
  nothing, and built sinks without source text.

## [0.3.0] - 2026-12-12

### Added

- `pklc build --target linux-riscv64` emits a freestanding RV64GC ELF
  executable, or a shared object with `--so`. The riscv64 selector reuses the
  AArch64 frame plan and the same GC root protocol, with memory homes only in
  this first version. Calls and static data addresses are PC-relative pairs
  (`auipc` plus `jalr` or `addi`), so the image runs at any load address and
  the linkers reject an absolute text relocation.

- `pklc lir --dump` prints the lower plan per function: frame shape, the
  integer call clobbers, register pins, shadow-root cells and the shared
  linear-scan placement of every virtual value. The text is deterministic, so
  two compilers or two allocator revisions can be diffed line by line.
  `--target win` and `--target linux` select the ABI and the frontend
  platform the matching build uses, so a Linux dump reports SysV clobbers and
  pins and resolves `_posix` module variants instead of Win64 ones. The
  default is the host build target. The dump covers the x64 selector only, and
  an ARM64 target is rejected.

- Native library artifacts. `pklc build --dll` requires `--target win` and
  writes a PE DLL; `pklc build --so` requires `--target linux`,
  `--target linux-arm64` or `--target linux-riscv64` and writes an ELF shared
  object. The default output is
  `<base>.dll` or `<base>.so`, and `-o` overrides it. The runtime is linked
  into the artifact, so 0.3.0 libraries are self-contained.

- `#[export]` and `#[export("name")]` on top-level, non-generic, non-async
  functions whose signatures use the ABI boundary. Export names must be C
  identifiers, and `pickle_init` and `pickle_free` are reserved.

- A host-callable `pickle_init` export. It runs the runtime seed and the module
  setup exactly once, is idempotent, and returns 0 on success. A throw that
  escapes the setup or an exported body is fatal: the library writes
  `uncaught exception: <message>` to stderr and exits 1. A host must not
  continue after such a call.

- C ABI version 2. The version 1 scalar mapping is unchanged: `int` crosses as
  `int64_t`, `float` as `double`, `bool` and `byte` as `uint8_t`, `char` as
  `uint32_t`, and a `void` return as `void`. Version 2 adds `string` and raw
  pointers. A string parameter is a borrowed NUL-terminated UTF-8 `const char*`,
  and NULL reads as the empty string. A string return is a library-allocated
  `char*` that the host releases with `pickle_free`; `pickle_free(NULL)` is a
  no-op and the export appears only when an export returns a string. A raw
  pointer crosses as `void*`. Exported functions use the platform C calling
  convention. This is the interoperability contract for DLL and shared-object
  hosts, not a C toolchain dependency: building or using a library never
  invokes a C compiler. A `byte` parameter is masked on entry, so a caller may
  leave the upper bits of the argument register unspecified.

- Generated `<artifact>.pki` and `<artifact>.h` beside every library. The
  `.pki` manifest is the language-neutral interface. It has its own schema
  version and carries the ABI version, artifact kind, target, and one record
  per export. The header declares `PICKLE_ABI_VERSION`, then `pickle_init`,
  then the exports in sorted order; it is a convenience for C and C++ hosts,
  not a build requirement. A failed interface write leaves neither a new
  header nor a partial manifest.

- `#[extern("library")]` declarations call C functions from a system library.
  The optional second string overrides the symbol name and the optional third
  string names a narrow integer return ABI. Imports use the PE import table on
  Windows and a PLT/GOT with `DT_NEEDED` on Linux; the runtime stays linked
  into the artifact. The boundary matches C ABI version 2, including strings
  and raw pointers. A string parameter is passed as a borrowed `const char*`.
  A string return is copied from the returned `char*` into a managed Pickle
  string, NULL becomes the empty string, and the foreign buffer stays owned by
  the callee. `int` remains 64-bit, so a C function returning a 32-bit or
  narrower integer names that width explicitly.

- Position-independent code generation for x86-64 and AArch64. Shared objects
  carry no absolute relocations in executable text. AArch64 materializes every
  symbol address with an ADRP/ADD pair, and the linker checks the pairing and
  the range before writing the image.

- Windows DLLs export through a sorted `.edata` table with
  `AddressOfEntryPoint` zero, so the loader runs no Pickle code under the
  loader lock. ELF shared objects are `ET_DYN` with no entry point, separate
  RX/R/RW segments, and a non-executable `PT_GNU_STACK`.

### Changed

- The x64 backend now caps slot pins so the shared allocator keeps registers
  for temporaries. A function with many hot slots used to pin every one of the
  seven Win64 callee-saved registers, which left the linear scan with an empty
  register set and spilled every temporary home, so each expression node paid
  a stack round trip. At most three slots are pinned now and the rest of the
  callee-saved set goes to the scan. `PKL_X64_PIN_LIMIT` overrides the cap, 0
  disables pins, and a value at or above the register count restores the
  previous placement.

- Improved runtime performance on both backends. `int` and `byte` list
  elements, class fields, and enum payloads now use tagged immediate storage
  when the value fits, instead of allocating a box per value; values outside
  the immediate window still fall back to boxed storage. A single-payload enum
  variant travels as one immediate word, so construction, tag reads, equality,
  and map keys skip the heap. Map growth tracks occupancy, class allocation
  uses the managed arena, and class predicates no longer allocate a closure
  per call. The x64 and AArch64 emitters inline constant-slot field reads and
  writes, class and enum checks, scalar list access, and tagged stores, so the
  common paths stay in the function body. Functions whose only potentially
  collecting call is a fatal panic no longer push a shadow frame on entry.

- The x64 and AArch64 emitters now lay out only reachable blocks and let a
  branch fall through when its target is the next block, inverting the
  condition when only the other arm is adjacent. Dead joins and redundant
  jumps no longer take space in every function.

- The backends now share argument classification, shadow-cell planning and
  stack-home placement. Both targets compute the same cell numbering and frame
  decision from one root plan, and the GC contract is documented in
  `runtime/gc/CONTRACT.md`. Generated code is unchanged.

- The shared middle end now verifies the program between construction and
  lowering. It rejects duplicate temp definitions, uses without a dominating
  definition, missing branch targets, out-of-range slots, globals, strings and
  functions, wrong call arity, and values whose representation does not match
  their use. The same pass checks the call effect summaries that the frame plan
  consumes: every direct callee has one, and a function with no calls is
  neither collecting nor throwing. A failed check is reported as a compiler
  error instead of producing a broken object. `PKL_VERIFY_MIR=0` disables the
  pass. Generated code is unchanged.

- List reads, writes and appends now lower through one shared fast path in the
  middle end instead of a separate inline sequence in each backend. The fast
  arm keeps the bounds and element-spelling checks the runtime body applies, and
  every case it cannot prove stays a call to the same runtime entry point. Both
  targets compile the same shape. `PKL_INTRINSIC_LIST_GET=0`,
  `PKL_INTRINSIC_LIST_SET=0` and `PKL_INTRINSIC_LIST_PUSH=0` turn the shared
  expansion off per operation and leave the call to the target's earlier inline
  path, so a regression can be bisected without rebuilding the architecture.
  `PKL_INTRINSIC_PUSH_MANAGED=0`, `PKL_INTRINSIC_PUSH_INT=0`,
  `PKL_INTRINSIC_PUSH_BOOL=0` and `PKL_INTRINSIC_PUSH_CHAR=0` narrow the append
  family to the kinds that remain enabled; an unset variant switch inherits the
  family switch.

- A list a function builds itself with `pickle_list_new_raw` now proves its raw
  scalar kind for the rest of that function, so reads, writes and appends on it
  skip the runtime raw bit test and the tagged/boxed decode. The fast arm of a
  read is the bounds check and one word load, a write stores the value word, and
  an append checks room in the current span and bumps the length. Growth still
  reaches the runtime body, which preserves the flag, and an index outside the
  list still calls the same entry point. The proof covers copies and slots whose
  every store agrees, refuses an address-taken slot, and never promotes a call
  result or parameter, so a list it cannot prove keeps the general spelling.
  `PKL_INTRINSIC_RAW_FAST=0` disables the proof.

- Managed allocation now has the same shared fast path. A call to
  `abiManagedAlloc` whose module defines the arena cells becomes the bump
  sequence directly in MIR: clamp the request to 8 bytes, round it up, send
  anything over 256 KiB or anything that does not fit the current chunk to the
  runtime entry point, and otherwise return `base + used` after advancing
  `used`. The slow arm is the same call, so free-list reuse, fresh chunks and
  the per-thread arena of a parallel program are unchanged.
  `PKL_INTRINSIC_MANAGED_ALLOC=0` keeps the call and restores the target's
  earlier inline path.

- Unboxing an `int` or `char` now uses one shared MIR shape: an odd slot word
  is a tagged scalar and decodes with an arithmetic shift, anything else is a
  box whose payload is word 3. The runtime body has no slow call, so the
  expansion replaces the call outright; both selectors stop emitting their own
  copy. `PKL_INTRINSIC_UNBOX=0` keeps the call and the earlier inline path.

- The small-int box cache now has a shared fast path too. A live table with a
  value in `0..8192` probes one slot: a hit returns the canonical box, a miss
  allocates 32 bytes from the bump arena, stamps the four words, and publishes
  the box into the slot without registering it, matching the runtime body's
  cache contract. A cold table, a value outside the cache, or a parallel-mode
  program keeps `pickle_box_i64`, which owns table construction and the
  per-thread table. `PKL_INTRINSIC_BOX=0` keeps the call and the x64 inline
  path.

- String concatenation has a shared fast path for results that fit one payload
  word. The ordinary packing case allocates 40 or 48 bytes from the bump arena,
  stamps the four header words, packs both payloads into one word and, at eight
  bytes, clears the terminator. Results longer than one word, empty operands and
  the generated-name shape keep `pickle_str_concat`, which owns the wide copy
  and the short-name intern table. A result that feeds a string builder keeps
  its call too, so the existing in-place append proof still recognizes the
  chain. `PKL_INTRINSIC_STR_CONCAT=0` keeps every call.

- The compiler now has shared value liveness and a target-parameterized
  linear-scan register allocator for the backends. Liveness follows CFG block
  flow, including loop back edges, and records which values cross a call,
  which cross a collecting call, and which loop-header polls can collect. The
  allocator honors fixed registers and hints, keeps a managed value that is
  live across a collection in its root cell, uses callee-saved registers for
  values that cross calls, and numbers spills deterministically. An allocation
  verifier checks register overlap, fixed constraints, call clobbers, saved
  registers and spill density. Integer and float register files are tracked
  separately even though both number from zero.

- The ARM64 backend keeps temporaries in registers chosen by the shared
  allocator instead of round tripping every value through its stack home.
  Values that cross a call take a callee-saved register, a managed value live
  across a collection stays in its root cell, and the registers the allocator
  hands out are saved and restored in the prologue and epilogue below the
  ordinary frame. The save area grows the frame but never moves an existing
  home. `PKL_A64_REGALLOC=0` restores the previous memory-only placement.
  Liveness runs on a predecessor worklist and records every range in one pass
  over the function, so a large inlined function no longer pays a rescan per
  value.

- Lists whose element type is `int`, `byte`, `bool`, or `char` store the value
  itself in each element slot instead of a tagged word or a box. Typed reads,
  writes, appends, fills, sorting, hashing, equality, and the collection
  helpers all use the compact spelling; generic access and serialization still
  present the boxed form, and range and byte-buffer builders keep the boxed
  spelling so programs compiled by an earlier compiler keep working.

- Map lookups for scalar and immediate-enum keys take an inline hash and
  probe path instead of entering the generic boxed-key body. String,
  composite, and mixed-representation keys keep the existing slow path, so
  results and tombstone behavior are unchanged.

- Interface calls test the receiver's exact class before falling back to the
  interface method table. A call on a final class, or on the class that
  declared the method, no longer walks the interface registry.

- Integer list sorting uses a radix pass over tagged words. Lists that hold
  boxed values keep the comparison-sort fallback, and negative or duplicated
  values order exactly as before.

- The optimizer now performs common-subexpression elimination and
  loop-invariant code motion for pure integer arithmetic, and folds constants
  through slots and across blocks. Division by a positive constant uses a
  multiply-and-shift sequence, and the x64 backend keeps the non-negative
  dividend case on that path without an `idiv`.

- Single-payload enum equality is compared inline, and scalar map subscripts
  unbox, look up, and re-box without a generic helper call. Byte and `int`
  values that fit the immediate window stay tagged through these paths.

- Float expressions keep several intermediate values in XMM registers across
  calls. On Win64 the nonvolatile registers are saved and restored in the
  prologue and epilogue; multi-use results are stored once with a clean spare
  copy, and a float returned by a call is forwarded directly from its result
  register.

- The x64 backend forwards a value that is already in `rax` straight to the
  next operand register instead of reloading its home. The forwarding entry is
  scoped to code emitted since the value was established, so inline helper
  sequences that use `rax` as scratch cannot leak that scratch data into an
  operand.

- Short substrings and short ASCII case-mapped results are interned instead of
  allocated, so repeated split fields and one-byte prefixes share one object
  with its hash already cached. Mutation still copies a shared value, so the
  language's value semantics are unchanged. Splitting on a one-byte separator
  and searching for a one-byte needle compare payload bytes directly, and the
  search tests a whole payload word at a time.

- The optimizer rewrites right-recursive `int` functions into loops. The
  single-call form loses the recursive call and its stack frame entirely; the
  two-call form keeps one call per iteration. Results are unchanged because
  wrapping `int` addition is associative.

- Small leaf functions are inlined at direct call sites. Field accessors,
  scalar setters, and short arithmetic helpers fold into the caller's block
  before the local value passes run, so the call frame, parameter traffic, and
  return copy disappear. A cloned store helper keeps its allocating fallback
  visible to the collector, and a call to a unit function still materializes
  the unit value when the front end gave the discarded result a temp.

- Inlining also covers short callees with branches, including multiple
  returns. Cloned bodies are limited to acyclic control flow, and each return
  writes its value into one shared result slot so the caller destination keeps
  a single definition. Calls in the middle of a hot loop that used to keep a
  frame now fold into the loop body.

- The x64 backend keeps a function's hottest locals in callee-saved registers
  and now uses the seventh Win64 register as well. Managed locals qualify only
  in functions that cannot trigger a collection, where pinning runs before
  shadow cells are assigned and a pinned value needs no cell of its own.

- ARM64 functions keep the local frame base in `x28`, so a slot or temp load
  is one access instruction with a folded offset instead of an address
  computation followed by a zero-offset access. Frames too large for the
  scaled immediate keep the old two-instruction form.

- Integer-keyed maps have dedicated lookup and store entry points. A lookup
  keeps its probe result so an immediately following store reuses the slot,
  and a store that only replaces a value no longer invalidates that cached
  probe.

- The shared small-integer box table covers `0` through `8191`, and the
  compiler's inline boxing path reads the same bound. Repeated boxing of one
  value in a block reuses the first box instead of allocating another.

- Dead list spans, map tables, and object headers return their blocks to the
  managed arena for reuse instead of growing the process. Small blocks use
  exact-size bins and larger ones power-of-two bins up to 256 KiB; only
  main-chunk blocks enter the shared bins, per-thread chunks stay private,
  strings are never recycled, and a map prices its block at its exact
  allocation size.

- Dead maps return their blocks to the arena as well. The sweep used to skip
  the map class, so every dropped map left its 64-byte block stranded for the
  life of the process; a compiler self-build held about 1 GB of them. The
  sweep now releases a map block like any other builtin, and `mapNew` already
  invalidates its last-lookup cache on entry, so an address a freed map used
  to occupy is safe to hand out again. A pinned 64 MiB self-build peak drops
  from 3,154 MB to 2,130 MB with wall time flat. Reusing a block that is
  larger than the request now returns the unused tail to its own bucket
  instead of losing the difference.

- Windows artifacts import `RtlMoveMemory` and `RtlFillMemory` from KERNEL32
  for the memory primitives instead of the Universal CRT. A generated
  trampoline swaps the value and length arguments for `memset`, so a produced
  executable now imports only KERNEL32 and starts without loading `ucrtbase`.

- List index guards drop their redundant lower-bound comparison when the index
  is a counter that starts at zero and every path through the loop keeps it
  there. A range analysis runs after intrinsic expansion, tracks signed 64-bit
  intervals over slots and temps, narrows on the true branch edge, and widens
  only at loop headers. Functions without a raw load, a bitwise combine and a
  zero comparison, or larger than 256 blocks or 512 slots, are left alone.
  `PKL_RANGE=0` turns the pass off.

- A global value numbering pass runs before the range analysis and reuses a
  value an earlier block already computed. Arithmetic repeats are found with a
  dominator walk, so a result computed on a dominating path is not evaluated
  again at a join. Non-string slot loads run a forward must-analysis instead,
  because a store or an escaped address can kill the value; a load is reused
  only when every predecessor agrees on the temp that produced it. String slot
  loads are never forwarded. `PKL_GVN=0` turns the pass off. On a compiler
  self-build the pass adds about 5 s, taking the build from about 107 s to
  about 112 s.

- The range analysis keeps only the facts that narrow a slot and shares a
  block's fact maps with its outgoing edges unless a branch narrows one. It
  used to store a full range for every tracked slot and copy both maps for
  every successor of every visit, which made the pass the largest single
  allocation jump in a self-build. The analysis also returns before the
  dead-code rebuild, so its maps are gone while the replacement instruction
  lists are built. On a compiler self-build the adaptive peak drops from
  3,187 MB to 2,889 MB and wall time from 106.2 s to 99.9 s.

- An ordinary `pklc build` links the emission result directly instead of
  serializing it to COFF bytes and reading it straight back. The in-memory
  object carries the same section bytes, symbol records and relocations, so
  the linked image is unchanged. Persisted objects and split links still use
  the byte form. A compiler self-build avoids a 14 MB object blob and a second
  copy of every section at the highest point of the build: the adaptive peak
  drops from 3,145 MB to 2,898 MB and wall time from 103.3 s to 99.4 s, with
  a byte-identical executable from both paths.

- The compiler pins its collector threshold at 48 MiB. The IR passes churn
  map and list spans that the collector's registered-allocation trigger does
  not see, so the adaptive target let a compiler self-build peak near 2.9 GB.
  The pin holds the largest in-repo build at 2,015 MB for about 28 s more wall
  time. It applies only to the compiler process, an explicit
  `PKL_GC_THRESHOLD` still wins, and the linked image is unchanged.

### Fixed

- An inline class or enum construction on ARM64 roots the new object in its
  shadow cell across the registration call. The emitter published the value
  through `storeTmp`, which writes the destination temp's register when the
  allocator placed it, so the shadow plan's root cell stayed empty while the
  call below could collect. The read back after the call used the same
  register, which the registration call may clobber because the IR call
  defines the destination rather than crossing it. A payload enum crashed on
  the first `match`. The emitter now stores and reloads the frame cell
  directly.

- A `#[manualAlloc]` value can no longer reach a managed position through a
  call argument or a collection literal. Passing the binding to a managed
  parameter, putting it in a list, tuple, or map literal, or reading an owned
  field into a managed binding or return value now reports E0504 instead of
  silently sharing the allocation with the collector. Owned parameters and
  owned fields still consume the value, and a binding moved into one is no
  longer rejected afterwards. `#[manualAlloc]` on a method parameter now has
  the same effect: the method takes ownership, may free the value, and a
  managed argument is rejected.

- A top-level function named `f` no longer breaks the runtime prelude. The
  GC finalizer keeps its callback in a local `f`, and the checker looked up a
  bare call name in the merged function table before the local scope, so any
  user `fn f` captured the prelude call and failed with a signature mismatch
  from inside the runtime. A callable local now shadows a function of the same
  name, the emitter lowers that call through the value, and a lambda that reads
  such a local captures it instead of a static trampoline of the module
  function. A local whose type is not callable does not hide a function of the
  same name, which is what the compiler's own `kind(pa)` helper relies on.

- A mutator that returned a dead span to the managed arena during a collection
  can no longer leave the collector waiting forever. `abiManagedRelease` walks
  the chunk list under `managedChunkLock`, and that loop carries a safepoint
  poll; a mutator that parked there kept the lock held while the collector
  waited for it at the barrier, so the sweep blocked on a lock whose owner
  could never be woken. The walk now runs inside a runtime-internal critical
  section, where a poll returns instead of parking, and the thread parks at its
  next poll after the lock is released. This was the intermittent
  `abi_safepoint_test` timeout seen under load.

- A spread call into a function value emits a verifiable module. The arity
  check on the spread list ended its panic arm with a branch into the block
  that performs the call, so the elements unboxed on the success arm were
  used at a join they did not dominate, and MIR verification rejected the
  function. The panic arm now ends with `unreachable`, which both backends
  emit as a trap. The named-target trampoline and enum constructor spread
  paths take the same change. Spread calls into a function value, a named
  target, and an enum variant all lower and verify.

- The x64 and ARM64 selectors release each function's blocks as soon as its
  bytes exist. A build that discards the module after lowering calls a
  dedicated entry point, and direct calls read callee parameter and return
  types from a signature table captured before the first release, so the
  module's function list does not keep the whole program's instruction graph
  alive through emission. Lowering the same module twice still works because
  the ordinary entry points leave the blocks in place. A compiler self-build
  of `cli/test.pkl` at a fixed 64 MiB collection threshold peaks near 3.15 GB
  instead of 3.20 GB.

- The lowering driver keeps the frontend result in its own call frame. The
  merged AST and resolved tables used to sit in the lowering function's stack
  slot until the object was written, so they stayed reachable through the
  optimization passes and the backend. Returning only the emitter output lets
  the collector reclaim that graph before lowering allocates its own. A
  compiler self-build of `cli/test.pkl` peaks near 4.2 GB instead of 4.8 GB,
  with the same wall time.

- The inlined bump allocator now checks the exact-size free bucket before it
  hands out a fresh slice. Every allocation site the compiler expands, class
  and enum construction and the box bump included, used to ignore blocks the
  runtime had already released into the size buckets, so a workload that
  allocated and collected kept taking new 1 MiB chunks and never reused the
  dead spans. A non-empty bucket now routes a request up to 8 KiB to the
  runtime body, which pops the block; larger requests always take the body
  because their buckets mix sizes and need its size-checked walk. A compiler
  self-build of `cli/test.pkl` peaks near 4.8 GB instead of 8.4 GB, in 101 s
  against 106 s for the same build on the merged compiler.

- The range analysis carries a temp's interval across a branch join and widens
  only on back edges. An inner-loop latch that increments a temp its header
  loaded used to read unknown once the body forked, which left the inner
  counter unbounded and kept the lower-bound compare in the body. The worklist
  now carries just the temps a block can read before defining them, and the
  bound a loop test proves is used when a header widens, so the next increment
  does not wrap and throw the lower bound away. `range_test.pkl` pins the fork
  join and the nested-loop guard.

- The range pass settles in one slot fixpoint. The restart rounds and their
  dominator queries are gone, and a block only carries the temps its successor
  reads before defining them. The pass over `compiler/midend/irop.pkl` fell
  from 223 s to about 4 s, and a compiler self-build with the pass enabled
  takes about 124 s instead of 145 s.

- Automatic collection now bounds the garbage it tolerates by the live set
  instead of letting the interval grow to the 2 GiB cap. The managed arena
  never returns a chunk to the OS, so the interval a cycle tolerates is arena
  space the process keeps, and the old policy let a churning compiler-sized
  workload hold gigabytes of dead objects between cycles. The interval is now
  half the live set with a 128 MiB floor, still capped at 2 GiB, and the time
  feedback respects the same bound. A self-host build of the test suite peaks
  near 6 GB instead of 20 GB, for a small increase in collection time.

- String values handed to C are now NUL-terminated even when their byte
  length is a multiple of eight. Every managed allocation and static
  descriptor reserves a terminator word, every append path clears it, and the
  x64 inline append-two fast path includes it in its capacity check.

- A single-threaded program no longer gets a safepoint poll in every loop. The
  runtime prelude defines `pickle_thread_spawn` in every image, so the emitter
  now emits a poll only when the image actually calls (or takes the address of)
  that entry point. The test is module-wide on purpose: once one Pickle thread
  exists, a worker can run any function while the collector waits, so every
  loop still needs its safepoint. Images that never spawn, including the
  self-host build driver, keep the original loop shape, which removes the
  build regression the unconditional polls introduced.

- The AArch64 `pickle_init` thunk now saves and restores `x30` around its
  calls. Without it the first `bl` overwrote the link register and the thunk
  returned into the middle of itself, hanging a real `dlopen` caller.

- The source bundle pin now matches the library runtime tree. A release
  compiler built with the old constant rejected its own embedded sources.

- The runtime's small-integer box cache and bool singletons are no longer
  registered with the collector. Their tables are raw storage the tracer
  cannot follow, so a registered entry could be swept while the cache still
  handed it out. The inline boxing path now publishes a small-value box into
  the cache table without registering it, and only boxes allocated outside
  the cache are registered.

- The x64 backend no longer records a float value as living in `rax` after a
  float slot store or a pinned float-slot load. Those forms move data through
  XMM registers, so a following copy could read stale `rax` and replace a
  stored float with the value left by an earlier instruction.

- The x64 encoder built the `movq r64, xmm` form with its ModRM fields and REX
  bits reversed. A float copied out of any XMM register other than `xmm0`
  wrote the wrong GPR, and the following store used whatever the compiler
  still believed was in `rax`.

- String slot reads are no longer forwarded into the temps that follow them.
  Forwarding hid the read from the append-owned analysis, which can otherwise
  grow a buffer in place after a copy of it was stored elsewhere; the test
  runner's group prefixes were the visible victim. Scalar and floating slot
  forwarding are unchanged.

- Windows environment lookup treated variable names as case-sensitive even
  though the platform is case-insensitive. Both the environment block and the
  requested key are now folded, so `PKL_NO_AUTO_GC`, `PATH`, and other
  uppercase names match. Programs that disable automatic collection now
  actually run with collection disabled on Windows.

- Automatic garbage collection no longer makes compiler builds several times
  slower. Maps are charged their reserved block at registration and sweep, the
  collection target follows the live set, live growth and bytes allocated
  (capped at 2 GiB) with time feedback, and serial sweep releases skip the
  arena chunk lookup. A build of `cli/test.pkl` takes 93.1 s with automatic
  collection versus 92.1 s with collection off.

### Notes

- 0.3.0 exports scalars, strings, and raw pointers. Lists, maps, classes, and
  other managed values still have no boundary ownership rule and are rejected.
  `Unit` parameters, generic functions, and async exports are rejected before
  any interface text is written. `void` is valid only as a return type.

- Shared-runtime artifacts (`--shared-runtime`) and a source-free `pklc` are
  deferred to 0.3.1 and 0.4. The artifact kind and the runtime linkage stay
  independent, so the same source can gain a shared-runtime mode without
  changing the export boundary.

## [0.2.0] - 2026-12-01

### Added

- Linux x86-64 self-hosted toolchain on the 0.2 line: a freestanding ELF
  writer and linker, SysV x86-64 lowering, POSIX runtime backends over raw
  syscalls, and cross-building from Windows. Verified on Ubuntu 26.04 with no
  C toolchain or libc: the release compiler is 13,231,992 bytes,
  SHA-256
  `9E02E7F6041D18F9E5C218AC7EA44786A29BA50CBF0AE515F4C85DD036109840`, and
  its self-rebuild is byte-identical once the same source bundle is appended.

- A POSIX stream backend (`abi_stream_posix`) mirroring the Windows stream
  symbols, so `std.fs` append/read works on Linux.

- A POSIX DNS resolver in `abi_net_posix`: `std.net.resolveHost` reads
  `/etc/hosts`, applies the `search`/`domain` and `ndots` settings from
  `/etc/resolv.conf`, sends A and AAAA queries over UDP to IPv4 or IPv6
  nameservers, decompresses the answer section, retries a truncated reply over
  TCP, and caches positive answers for their TTL. `std.net.reverseLookup`
  answers from `/etc/hosts` and falls back to a PTR query.

- Linux AArch64 (ARM64) self-hosted toolchain: an AArch64 backend over the
  same IR, an AArch64 ELF writer and linker with native stubs, and
  `build --target linux-arm64` in both drivers. The release compiler and the
  compiler it builds from its own source are byte-identical once the same
  source bundle is appended (9,013,112 bytes, SHA-256
  `ABA5AC7900D39A4BE54FB85D4EDCD28F38AD4CF33D9D39B58C7E12B1DF4AF971`),
  so ARM64 reaches its own fixed point. Verified under `qemu-aarch64` only.

- `runtime.abi_sysno` now owns every Linux syscall number, argument shape and
  arch-specific open flag, with separate x86-64 and AArch64 bodies. A module
  may also ship as `<name>_<platform>_<arch>.pkl`, and `runtime.abi_sys`
  exports `SYS_ARCH` so the CLI can default to the host's instruction set.

- Full `pklc` command parity on Windows x64, Linux x86-64, and Linux AArch64.
  The POSIX front end now provides `run`, `build` (including `--target win`),
  `check`, `new`, `test`, the package commands, and the diagnostics. Platform
  bodies live in loader-selected `cli/env_*` and `cli/testlane_*` modules, and
  `cli/host_*` exposes `IS_POSIX` as a compile-time constant.

- In-process ZIP extraction in `cli/zip.pkl`: central-directory parsing, stored
  and deflated members, CRC-32 verification, one-directory stripping, and
  normalization of backslashes and leading `./` in member names. Extraction
  rejects absolute names, `..`, duplicates, symlinks, and oversized archives.
  Package installs no longer call `tar.exe`.

- POSIX TLS in `runtime/abi_tls_posix.pkl`: an `openssl` CLI bridge over a Unix
  socket pair with `fork`/`execve` and a single-threaded `poll` relay. `std.tls`
  and HTTPS registries work on Linux x86-64 and AArch64, with certificate
  verification on by default and the verify detail carried in `NetError.code`.

- `pklc test` builds native harnesses on Linux: the POSIX test lane selects the
  AArch64 backend, ELF writer, and linker on AArch64, writes harnesses without
  an `.exe` suffix, and marks them 0755 with `fchmodat`. `pklc build` also
  marks Linux executables 0755.

### Changed

- The toolchain version now has a single source of truth in
  `compiler/version.pkl` and follows Semantic Versioning. Development builds
  carry a `-dev.N` pre-release identifier; only releases are tagged.

- The runtime archive is retired. Programs are lowered with their import
  closure into one object, so `pklc build` links a program itself. The
  committed `tools/diff/rtlib.ar` is removed, and the seed's middle argument is
  a historical placeholder that callers fill with `picklescript.toml` and the
  driver ignores.

- Release archives are single-file: `picklescript.toml`, `runtime/`, and
  `stdlib/` are appended to each compiler as a content-addressed bundle that is
  extracted once to the user cache. `tools/pklc_bundle.ps1` builds, appends, and
  verifies it.

- `build.ps1` reports elapsed time and a progress bar while the seed compiles,
  and reads both output pipes asynchronously so a chatty child cannot deadlock
  the build.

### Fixed

- The POSIX release images unpacked their embedded source bundle through
  whole-file reads and a fresh SHA-256 pass, so the first run could spend minutes
  and several gigabytes before reaching the command. The extractor now reads the
  footer and payload with raw file descriptors, writes each entry from that
  buffer, and relies on the bundle hash already checked from the footer.

- The POSIX DNS cache now stores every address the ABI can return (up to 32)
  instead of truncating an answer to eight on a cache hit. Cached answers expire
  at the shortest CNAME or address TTL, so an alias cannot outlive its target.

- POSIX TLS could deadlock when `openssl` was spawned while another thread held
  a runtime lock: the forked child re-entered the runtime before `execve`. The
  same child-side `worldAcquire` remained in `run_cmd`, and spawn pipes and
  sockets were not close-on-exec, so a concurrent `fork` could inherit another
  session's error pipe and leave it blocked forever. Every forked child now
  runs only raw syscalls, spawn descriptors are close-on-exec at creation
  (`pipe2`, `SOCK_CLOEXEC`, `accept4`), and the child marks anything else with
  `close_range`.

- POSIX TLS reads failed when OpenSSL's self-signed certificate warning arrived
  after the handshake buffer was cleared. `s_client` prints both
  `verify error:num=...` and `Verification error: ...` for a self-signed peer
  even when verification is off; both are now treated as non-fatal.

- Closing a POSIX TLS session killed the `openssl` child immediately, so
  plaintext that `tlsWrite` had handed to the child but not yet seen on the
  wire could be truncated. A successfully established session now drains the
  relay for a short, bounded grace period after the stdin EOF, which finishes
  the buffered records and lets close_notify reach the peer.

- The POSIX TLS server put its PKCS#12 import and PEM in predictable `/tmp`
  names, opened the PFX 0666, and left the PEM until close. Each session now
  gets a CSPRNG-named 0700 directory, the PFX and PEM are created exclusively
  with 0600, and the directory is removed when the session closes.

- ZIP validation checked each member against the per-member limit but never the
  archive total, so five 64 MiB members could inflate 320 MiB despite the
  documented 256 MiB cap. `zipMembersSafe` now sums the central-directory
  uncompressed sizes and rejects the whole archive before extraction.

- AArch64 integer comparisons used the float condition codes, so `<` and `<=`
  against a negative value behaved like an unsigned compare and loops such as
  `while (i < 0)` never ran. Float compares keep the `MI`/`LS` tests that
  `fcmp` needs.

- `list_dir` on AArch64 opened directories with the x86-64 `O_DIRECTORY`
  value (`0x10000`), which is `O_DIRECT` on that architecture; every listing
  failed with `EINVAL`. The flag now comes from the per-arch syscall seam.

- AArch64 `O_NOFOLLOW` also came from the x86-64 value (`0x20000`), which is
  `O_DIRECT` on AArch64. `abiIsDirLink` then treated every real directory as a
  link, so `removeTree` failed on non-empty trees and a cached package install
  could not replace its old directory. Both open flags now come from the
  selected `runtime.abi_sysno` body.

- ELF and COFF objects now pad every global slot to eight bytes. A one-byte
  `bool` initializer in `cli/package.pkl` had misaligned later globals; the
  first AArch64 `ldaxr`/`stlxr` on an odd address raised SIGBUS. A regression
  test checks the emitted data layout.

- Building the Windows driver failed after the package helpers moved into
  `cli/package.pkl`: `cli/pklc.pkl` used `lowerText` and the `*Text` string
  helpers without importing them. The import list now covers every helper it
  calls.

- AArch64 `thread_spawn` passed the closure environment in `x1` while the
  closure reads it from `x0`, so the first spawn segfaulted. The clone stub
  also put `child_tid` in the `tls` slot and tested stale condition flags
  after `svc`, so `thread_join` could unmap a live thread's stack. The stub
  now follows the AArch64 `clone` argument order and compares the result.

- `thread_join` on Linux waited on the child-only TID word with a private
  futex. The child writes that word only after it starts, so the parent could
  read zero and unmap a live stack; the kernel's exit wake is shared, so a
  private wait never returned either. Both TID pointers now name handle word
  0, which `CLONE_PARENT_SETTID` writes before `clone` returns, and the wait
  is a shared `FUTEX_WAIT`. The zero ctid had made join return immediately on
  x86-64, which hid the race until a sleeping thread outlived the join.

- Unary float negation on AArch64 subtracted the IEEE-754 bit pattern from
  zero, so negating `1.0` produced `-4.0`. It now uses `fneg`.

- A function with more than eight float parameters loaded a stack-passed
  float through `d0` before saving the register arguments, clobbering the
  first parameter. Register arguments are saved first.

- AArch64 `sdiv` does not trap: a zero divisor returned zero and
  `INT64_MIN / -1` returned `INT64_MIN`, where x86-64 raises `SIGFPE`. Both
  cases now trap, matching the IR optimizer's assumption that they do.

- A source-built `pklc.exe` trusted the source cache whenever the hardcoded
  bundle stamp matched, so an older release's cached runtime and stdlib could
  shadow the checkout. The running executable's footer is now the authority: a
  CLI built from source ignores the cache and reads this checkout.

- The same source-built CLI left its workspace root at `dist\`, so a program
  outside the checkout could not resolve the always-imported runtime prelude.
  With no embedded footer it now uses the nearest checkout root above the
  executable (the directory holding `picklescript.toml`, `runtime` and
  `stdlib`).

- The committed seed emits inline map gets that read a map's `entries` pointer
  at word 6, while the current compiler emits word 5, so a compiler built by
  the seed and one built by the current compiler disagreed about the same
  object. Map objects keep the 48-byte size word and allocate one extra word
  that mirrors `entries` on creation and growth; the collector does not trace
  the mirror.

- A standalone program that called `expect(...)` failed to link because the
  runtime prelude did not import `runtime.abi_expect`. The test harness added
  that import separately; the prelude now provides it for every program.

- The `expect` failure body called the Win32 exit builtin directly, so every
  program lowered for Linux linked `ExitProcess` and failed with an unresolved
  symbol once the prelude imported that module. It now exits through the
  platform seam, which is `ExitProcess` on Windows and `exit_group` on Linux.

- A name used only inside a string interpolation was not import-canonicalized,
  so its module was never resolved. Interpolation expressions now run the same
  import pass as any other expression.

- The self-host linker read a member's phase-A class count one slot past the
  end of the count list, so linking a program whose selected member was last
  in the member list read past the end while re-lowering it. Counts are now
  indexed per member, a class count is persisted beside the object cache, and
  a class-bearing member is never served from the salt-free phase-B cache.

### Security

- The package manager no longer trusts the lockfile for install locations.
  Entries must name a package, version and module that match the registry
  response, and their paths are re-derived from that identity and confined to
  `.pickle/packages`; absolute paths, `..` segments and renamed modules are
  rejected.

- Downloads require a caller-supplied SHA-256 pin and an HTTPS URL (plain
  HTTP only on loopback). Redirects to another origin drop `Authorization`,
  `Cookie` and `Proxy-Authorization`, and response headers are never used as
  an integrity source.

- Manifest and lockfile names, versions and dependency edges are validated
  before use: reserved runtime module names are refused, generated TOML is
  escaped, bundled crates take precedence over generated maps, and every
  dependency must be reachable at a version satisfying both its recorded
  constraint and the manifest's.

## [0.1.0] - 2026-11-27

### Added

- The Windows x64 self-hosted PickleScript toolchain: compiler, CLI, package
  manager, test harness, PE linker, and the standalone `pklc` release driver.

[Unreleased]: https://github.com/pickle-foundation/Picklescript/compare/v0.4.3...HEAD
[0.4.3]: https://github.com/pickle-foundation/Picklescript/releases/tag/v0.4.3
[0.4.2]: https://github.com/pickle-foundation/Picklescript/releases/tag/v0.4.2
[0.4.1]: https://github.com/pickle-foundation/Picklescript/releases/tag/v0.4.1
[0.4.0]: https://github.com/pickle-foundation/Picklescript/releases/tag/v0.4.0
[0.3.0]: https://github.com/pickle-foundation/Picklescript/releases/tag/v0.3.0
[0.2.0]: https://github.com/pickle-foundation/Picklescript/releases/tag/v0.2.0
[0.1.0]: https://github.com/pickle-foundation/Picklescript/releases/tag/v0.1.0
