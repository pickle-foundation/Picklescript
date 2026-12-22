# Limitations

This page records behavior that is missing, inconsistent, or surprising in `0.4.0`. Each entry describes the current implementation, not a planned change.

## Types and values

| Limitation | Observed behavior | Workaround |
| --- | --- | --- |
| Structs alias | Assignment and parameter passing share the struct object; `==` compares identity | Copy fields explicitly; write a comparison method |
| Struct constructors | Rejected at check time: `structs do not support constructors` for a constructor, ``structs do not support `init` blocks`` for an init block | Use the implicit positional constructor and a static factory |
| Generic classes and structs | Parse, but instantiation is not lowered; fields keep the type parameter | Use a concrete type, a tuple, or a generic function |
| Generic methods | A method with its own `<T>` fails with `unknown type T` | Move the generic logic to a free function |
| Tuple equality | `==` compares identity, so separately written equal tuples are unequal | Compare elements individually |
| List and map equality | `==` compares identity, not contents | Compare lengths and elements, or write a helper |
| Enum payload access | Fields cannot be read by name; only positional `match` binding works | Match the variant |
| Enum to integer | `enumValue as int` is rejected with E0363 | Store the numeric value in a separate field or map |

## Functions and declarations

| Limitation | Observed behavior | Workaround |
| --- | --- | --- |
| Named arguments on builtins and function values | Rejected with E0410 | Use names on user-defined declarations; pass positionally elsewhere |
| Rest parameters | Rejected at parse time with `rest parameters (...) are not supported yet` | Take a `List<T>` |
| Operator overloading | The declaration is rejected by the checker; the builtin operator remains in effect | Use a named method |
| Nested named functions | A `fn` declaration inside a function is a parse error | Use a module-level helper or a lambda |
| Closure mutation | Assigning to a captured local is rejected by codegen | Capture an object and mutate its field |
| Default arguments on function values | A function value does not carry defaults; a call through it requires every argument | Pass all arguments explicitly |

## Control flow and matching

| Limitation | Observed behavior | Workaround |
| --- | --- | --- |
| Match exhaustiveness | Checked at runtime, not compile time; a missing arm aborts | Include `_` or every variant |
| Range patterns | `case 0..=3` is a parse error | Use guards: `case v if v >= 0 && v <= 3` |
| Union narrowing with `match` | A type-name arm such as `case Dog ->` is rejected with E0364 because it would otherwise bind every value; `match` does not narrow a union by type | Use `is` and `as`/`as?` |
| `some(x)` as an expression | Rejected with E0351 and a note naming the supported forms | Construct an option with a typed `let`, for example `let v: int? = 3` |
| `x == none` | Rejected with E0308 and a note naming the supported forms | Use `isNone()`, `if (let none = value)`, or `if (let some(v) = value)` |
| `try` as an expression | `let x = try { ... }` is a parse error | Assign inside the blocks |
| `in` with a range | The right side must be a list, map, or string | Test the bounds directly |

## Object model

| Limitation | Observed behavior | Workaround |
| --- | --- | --- |
| Visibility | `private`, `protected`, and `public` parse but are not enforced | Treat them as documentation |
| `deinit` | Parsed but never runs | Release resources explicitly |
| Interface inheritance | `interface B extends A` parses, but inherited calls fail at codegen | Repeat the methods in `B` or use one flat interface |
| Interface default methods | A body is accepted, but implementers must still define the method and interface calls fail | Declare abstract methods only |
| Interface constants | `Counted.KIND` is an unknown member | Use a class constant or a free constant |
| Enum methods | A method declaration inside an enum is a parse error | Use a free function with a `match` |
| `str(enumValue)` | Rejected | Use a `match` that returns a string |

## Text and numbers

| Limitation | Observed behavior | Workaround |
| --- | --- | --- |
| `toUpper`/`toLower` | ASCII-only; non-ASCII scalars are unchanged | Use `std.text.casing` or `std.text.unicode` |
| `substring` offsets | Byte offsets; a range can split a UTF-8 scalar | Use scalar offsets from `chars()` or `std.text.utf8` |
| `str` argument types | Accepts only `int`, `float`, `bool`, `char`, and `List<byte>` | Use `format` or a method |
| Implicit numeric conversion | None between `int` and `float` | Cast with `as` |

## Async and threads

| Limitation | Observed behavior | Workaround |
| --- | --- | --- |
| `await` caching | Awaiting the same future twice runs the body twice | Await once and store the result |
| Async parallelism | `await` runs inline on the calling thread | Use `spawn` or `task` |
| Channels | `Channel` stores `int` only | Encode values or use shared state with a mutex |
| Task failure detail | A `throw` makes `join()` return false, but `message()` can be `none` | Use `assert` for invariants or log inside the task |

## Native libraries and C interop

| Limitation | Observed behavior | Workaround |
| --- | --- | --- |
| Boundary value types | Exports and externs accept scalars, `string`, and `*T` only; lists, maps, tuples, options, classes, structs, enums, interfaces, and function values are rejected | Convert to a scalar, string, or pointer at the boundary |
| `void` parameters | `void` is valid only as a return type | Take no parameters, or pass an explicit sentinel |
| Generic and async exports | Rejected by the checker | Wrap a concrete synchronous function |
| Escaped throws | A throw from setup or an exported body prints `uncaught exception: <message>` and exits the host process with status 1 | Catch expected failures inside the export; do not continue after a fatal call |
| Raw pointer lifetime | The library passes a `*T` through as `void*` without dereferencing or freeing it | Keep the pointee alive for the call and agree on its layout |
| Shared-runtime libraries | One runtime artifact serves one library, because class ids are compile-time constants. `--shared-runtime` writes `pickle_runtime.dll` on Windows or `libpickle_runtime.so` on Linux | Use the self-contained artifact, or build a single library per runtime artifact |
| Extern return widths | `int` is 64-bit, so a narrower C return needs the third `#[extern]` string | Name the width: `u8`, `i32`, `u64`, `f64`, and so on |

## Platform and toolchain

| Limitation | Observed behavior | Workaround |
| --- | --- | --- |
| Linux TLS backend | Uses the system `openssl` command-line tool over a local socket pair; the host needs it on `PATH` | Install the `openssl` package |
| `run_spawn` on Linux | Not ported; every call returns no handle, and the `proc_*` calls report nothing | Use `run_cmd` for a blocking capture |
| ARM64 execution | Cross-builds and self-hosts; the compiler and runtime lane run natively on GitHub Actions ARM64 runners, local checks use `qemu-aarch64` | No native ARM64 timing baseline |
| riscv64 execution | Cross-builds executables and shared objects; output parity is checked under `qemu-riscv64`; no verified hardware path and no riscv64 loader on the test host | Treat as an experimental cross-compilation target |
| `pklc publish` without a token | Prints manual submission instructions and exits 1 | Set `PICKLE_TOKEN` or `.pickle/token` |

## Next

[Standard library](../stdlib/README.md) is the module reference.
