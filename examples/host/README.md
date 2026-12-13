# Native host examples

A tiny library plus C, C++ and Python hosts that cover the four ABI boundary
cases:

- a scalar parameter and return,
- a borrowed string parameter,
- a library-owned string return that the host releases with `pickle_free`,
- a raw pointer.

`bridge.pkl` is the library. Building it writes `bridge.h`, `bridge.pki`,
`bridge.pc` and `bridge-config.cmake` beside the artifact. A DLL build also
writes `bridge.def`, the export list a Windows host turns into a link-time
import library without reading the export table itself.

## Build the library

Windows:

```powershell
pklc build --dll bridge.pkl -o staged/bridge.dll
```

Linux:

```sh
pklc build --so bridge.pkl -o staged/bridge.so
```

## Linux hosts

The C and C++ hosts link against the artifact through the generated `.pc`
file:

```sh
PKG_CONFIG_PATH=staged cc host.c -o staged/host $(pkg-config --cflags --libs bridge)
LD_LIBRARY_PATH=staged ./staged/host
```

```sh
PKG_CONFIG_PATH=staged c++ host.cpp -o staged/host-cpp $(pkg-config --cflags --libs bridge)
LD_LIBRARY_PATH=staged ./staged/host-cpp
```

CMake uses the generated config:

```sh
cmake -S . -B build -Dbridge_DIR=staged
cmake --build build
LD_LIBRARY_PATH=staged ./build/host
```

## Windows hosts

A DLL is linked through an import library. Make one from the generated `.def`
file with the toolchain you already have:

```powershell
# MinGW or w64devkit
dlltool -d staged\bridge.def -l staged\libbridge.dll.a -D bridge.dll

# MSVC
lib /def:staged\bridge.def /out:staged\bridge.lib /machine:x64
```

Then link the C host:

```powershell
gcc host.c -o staged\host.exe -Istaged staged\libbridge.dll.a
.\staged\host.exe
```

The generated CMake config picks up `lib<name>.dll.a` or `<name>.lib` when it
sits beside the DLL, so this also works after the import library exists:

```powershell
cmake -S . -B build -G "MinGW Makefiles" -Dbridge_DIR=staged
cmake --build build
.\build\host.exe
```

The Python host needs no import library. It loads the DLL directly:

```powershell
python host.py staged
```

## Every host

Each host calls `pickle_init` once, runs the four cases, prints one line per
case, and exits 0 only when every value is correct.
