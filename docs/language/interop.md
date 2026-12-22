# Native libraries and C interop

A PickleScript program can be an executable or a native library. `pklc build --dll` writes a Windows DLL, and `pklc build --so` writes an ELF shared object for Linux x86-64, Linux AArch64, or Linux riscv64. In the other direction, `#[extern]` declarations call functions from a system C library.

The boundary is C ABI version 2. It is a contract for DLL and shared-object hosts, not a C toolchain dependency: building or using a library never invokes a C compiler.

## Building a library

Mark a top-level function with `#[export]` or `#[export("c_name")]`:

```pkl
module bridge

#[export("pickle_add")]
fn add(a: int, b: int) -> int {
    a + b
}

#[export]
fn greet(name: string) -> string {
    "hello " + name
}
```

Build it for the required target:

```text
pklc build --dll bridge.pkl -o bridge.dll
pklc build --so --target linux bridge.pkl
pklc build --so --target linux-arm64 bridge.pkl
pklc build --so --target linux-riscv64 bridge.pkl
```

| Flag | Required target | Default output |
| --- | --- | --- |
| `--dll` | `win` | `<base>.dll` |
| `--so` | `linux`, `linux-arm64`, `linux-riscv64` | `<base>.so` |
| `--shared-runtime` (with `--dll` or `--so`) | `win`, `linux`, `linux-arm64`, `linux-riscv64` | `<base>.dll` plus `pickle_runtime.dll`, or `<base>.so` plus `libpickle_runtime.so` |

A library needs at least one exported function. The PickleScript runtime is linked into the artifact by default, so a library is self-contained.

`--shared-runtime` writes the runtime artifact beside the library and imports the runtime from it. On Windows the artifact is `pickle_runtime.dll`; on Linux it is `libpickle_runtime.so`. The library then carries only its own code. Both images come from one compilation, so class ids and string ids agree, and the library's `pickle_init` calls into the runtime artifact before registering classes. The runtime artifact has no `pickle_init` of its own. The Linux library records `$ORIGIN` as its run path, so `dlopen` finds the runtime artifact in the library's directory. One runtime artifact serves one library: class ids are compile-time constants and are not negotiated across separately built libraries.

A shared-runtime library also checks the runtime artifact's ABI level when the host calls `pickle_init`. The runtime artifact answers `pkl_runtime_abi` with the level it was built at, and the library compares that answer with its own copy before any class registration or static initializer runs. Rebuilding only one half of the pair is refused instead of crashing later: the process prints `pickle: runtime ABI mismatch: this library and the loaded runtime artifact were built by different PickleScript versions; rebuild both with the same pklc` on stderr and exits 1. The level lives in `runtime.abi_runtime.RUNTIME_ABI_VERSION` and is bumped when the shared boundary changes in a way an older library cannot survive.

The x86-64 shared-runtime pair has been loaded by a Python `ctypes` host on Linux, and the AArch64 pair by a PickleScript host under `qemu-aarch64`. qemu proves output parity only; it is not a native ARM64 speed measurement.

The Linux x86-64 shared object links directly into C and C++ hosts. The writer emits a section header table, so GNU `ld` reads the dynamic symbol and hash tables the same way it reads a system library's, the host executable records a `DT_NEEDED` entry, and the dynamic loader resolves the exports at start-up. The AArch64 pair builds and runs a C host under `qemu-aarch64` with the distribution's cross compiler, and the riscv64 artifacts are checked structurally on the test host, which has no riscv64 sysroot or dynamic loader. qemu proves output parity only; it is not a native ARM64 speed measurement.

Each library build writes its interface and build metadata beside the artifact:

| File | Purpose |
| --- | --- |
| `<artifact>.pki` | The language-neutral interface manifest |
| `<artifact>.h` | A C and C++ header, generated for convenience |
| `<artifact>.pc` | A pkg-config file, queried as `pkg-config --cflags --libs <stem>` |
| `<artifact-stem>-config.cmake` | A CMake package config that defines the imported target `<stem>` |

A DLL build also writes `<artifact>.def`, the export list with `pickle_init` and every exported function. A Windows host turns it into a link-time import library with the toolchain it already has:

```text
dlltool -d bridge.def -l libbridge.dll.a -D bridge.dll    (MinGW or w64devkit)
lib /def:bridge.def /out:bridge.lib /machine:x64           (MSVC)
```

A Linux host links the shared object directly; no import library is involved:

```text
PKG_CONFIG_PATH=staged cc host.c -o host $(pkg-config --cflags --libs bridge)
LD_LIBRARY_PATH=staged ./host
```

A CMake host points `bridge_DIR` at the staged directory and links the imported target `bridge`. The config also picks up `lib<stem>.dll.a` or `<stem>.lib` on Windows when it sits beside the DLL.

Other languages can read the `.pki` file, or open the artifact at run time with `dlopen`, `ctypes`, or the platform equivalent.

## Export rules

An exported function must be a top-level, non-generic, non-async function. It cannot take a rest parameter, and its parameters and return value must stay inside the ABI boundary. A parameter default applies only to PickleScript call sites; the C signature still carries every parameter.

The external name is the function name unless the attribute supplies one. A name must be a C identifier: ASCII letters, digits, and underscores, not starting with a digit. C and C++ keywords are rejected. `pickle_init` and `pickle_free` are reserved. A duplicate external name is a compile error.

A function cannot be both `#[export]` and `#[extern]`.

## ABI types

The version 1 scalar mapping is unchanged, and version 2 adds strings and raw pointers.

| PickleScript | Parameter | Return |
| --- | --- | --- |
| `int` | `int64_t` | `int64_t` |
| `float` | `double` | `double` |
| `bool` | `uint8_t` | `uint8_t` |
| `byte` | `uint8_t` | `uint8_t` |
| `char` | `uint32_t` | `uint32_t` |
| `string` | `const char*` | `char*` |
| `*T` | `void*` | `void*` |
| `void` | not a parameter | `void` |

`void` is valid only as a return type. A `byte` parameter is masked on entry, so a caller may leave the upper bits of the argument register unspecified. Exported functions use the platform C calling convention.

Other managed values do not have a boundary ownership rule yet. Lists, maps, tuples, options, classes, structs, enums, interfaces, and function values are rejected in an exported or extern signature.

## Strings

A `string` parameter is a borrowed NUL-terminated UTF-8 `const char*`. The library copies the bytes before the call returns, so the host may free or reuse the buffer once the call is over. NULL is read as the empty string.

A `string` return is a library-allocated NUL-terminated UTF-8 `char*`. It is never NULL, including when the byte length is a multiple of eight. The host releases it with `pickle_free`:

```c
char *message = greet("world");
if (message != NULL) {
    puts(message);
    pickle_free(message);
}
```

`pickle_free` is exported only when at least one export returns a string, so a scalar-only library keeps a smaller export table. `pickle_free(NULL)` is a no-op. Pass only pointers returned by the same library, and pass each one once.

## Raw pointers

A `*T` crosses as `void*` in both directions. The library passes the value through unchanged: it does not dereference it, copy the pointee, or free it. The host keeps the pointee alive for the duration of the call and agrees with the library on its layout.

## Initialization and fatal errors

Call `pickle_init` once before the first export. It runs the runtime seed and module setup exactly once, is idempotent, and returns 0 on success.

```c
if (pickle_init() != 0) {
    return 1;
}
```

A throw that escapes setup or an exported body is fatal to the host process. The library writes `uncaught exception: <message>` to stderr and exits with status 1. There is no recoverable error return at the boundary, so a host must not continue after such a call. Catch expected failures inside the exported function and return a normal value.

## The `.pki` interface

For the `bridge` module above, `bridge.pki` contains:

```text
pki 1
abi 2
kind dll
target win
artifact bridge.dll
init pickle_init int32_t
export greet char* 1 char*
export pickle_add int64_t 2 int64_t int64_t
export pickle_free void 1 void*
end
```

The first line names the `.pki` schema version, which is independent of the ABI version on the second line. The remaining records describe the artifact and the sorted exports. `pickle_free` appears only when an export returns a string.

Records are whitespace separated. A `char*` in a parameter position is a borrowed string. A `char*` in the return position is a library-owned string that the host releases with `pickle_free`. `void*` is a raw pointer passed through unchanged.

The generated header declares `PICKLE_ABI_VERSION`, then `pickle_init`, then the exports in sorted order. The header is a convenience; it is not required to build or use the library.

## Host example

Any language with a C foreign-function interface can load the library. With Python `ctypes` on either platform:

```python
import ctypes

lib = ctypes.CDLL("bridge.so")
lib.pickle_init.restype = ctypes.c_int
lib.greet.argtypes = [ctypes.c_char_p]
lib.greet.restype = ctypes.c_void_p
lib.pickle_free.argtypes = [ctypes.c_void_p]
lib.pickle_free.restype = None

if lib.pickle_init() != 0:
    raise SystemExit(1)

p = lib.greet(b"world")
print(ctypes.string_at(p).decode())
lib.pickle_free(p)
```

On Windows use `ctypes.WinDLL("bridge.dll")`. A C or C++ host includes the generated header and links the artifact: a Linux host through the `.pc` or CMake file, a Windows host through an import library made from the `.def` file. A host can also load the library dynamically and resolve the exported symbols by name.

## Calling C functions

`#[extern("library")]` declares a function that the loader resolves from a system library. The declaration has no body.

```pkl
#[extern("kernel32.dll")]
fn getTicks() -> int

#[extern("libm.so.6", "sqrt")]
fn cSqrt(x: float) -> float

#[extern("libc.so.6", "strlen", "u64")]
fn cStrLen(s: string) -> int

#[export]
fn elapsed_ms() -> int {
    getTicks()
}
```

The first argument is the library name. Use the DLL name on Windows (`kernel32.dll`, `ucrtbase.dll`) and the SONAME on Linux (`libc.so.6`, `libm.so.6`). The optional second argument overrides the C symbol name.

The optional third argument names a narrow return ABI. `int` is 64-bit at the boundary, so a C function that returns a narrower integer must name that width: `u8`, `i8`, `u16`, `i16`, `u32`, `i32`, `u64`, `i64`, `usize`, `isize`, `ptr`, `f64`, `bool`, or `void`. The trampoline narrows or sign-extends the result to the declared PickleScript type. The width must match the declared return type. A string return always uses `char*`, so the third argument is omitted for it.

Extern parameters and returns use the same C ABI version 2 boundary as exports:

- A `string` parameter is passed as a borrowed `const char*`.
- A `string` return is copied from the returned `char*` into a managed PickleScript string. NULL becomes the empty string. The foreign buffer stays owned by the callee, so the compiler never frees it.
- A `*T` parameter or return crosses as `void*`.

On Windows, imports use the PE import table. On Linux, an import gets a PLT stub, a GOT slot, a `JUMP_SLOT` relocation, and a `DT_NEEDED` entry. An artifact with no imports keeps the freestanding layout. The host loader resolves imports when the program starts or the shared object is opened.

## Limits

Exports and externs currently carry scalars, strings, and raw pointers only. Function pointers, callbacks, and managed collections do not cross the boundary. See [Limitations](limitations.md) for the current list.

## Next

[Unsafe code](unsafe.md) covers raw pointers and memory inside PickleScript.
