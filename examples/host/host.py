"""A Python ctypes host for the bridge example library.

Run it from the directory that holds the library, or pass that directory as
the first argument:

    python host.py path/to/library-directory

The same script works on Windows (WinDLL) and Linux (CDLL).
"""

import ctypes
import os
import sys


def load(directory: str) -> ctypes.CDLL:
    if sys.platform == "win32":
        path = os.path.join(directory, "bridge.dll")
        loader = ctypes.WinDLL
    else:
        path = os.path.join(directory, "bridge.so")
        loader = ctypes.CDLL
    return loader(path)


def main() -> int:
    directory = sys.argv[1] if len(sys.argv) > 1 else "."
    lib = load(directory)

    lib.pickle_init.restype = ctypes.c_int
    lib.pickle_add.argtypes = [ctypes.c_int64, ctypes.c_int64]
    lib.pickle_add.restype = ctypes.c_int64
    lib.pickle_name_len.argtypes = [ctypes.c_char_p]
    lib.pickle_name_len.restype = ctypes.c_int64
    lib.pickle_bump.argtypes = [ctypes.POINTER(ctypes.c_int64)]
    lib.pickle_bump.restype = ctypes.c_int64
    lib.pickle_greet.argtypes = [ctypes.c_char_p]
    lib.pickle_greet.restype = ctypes.c_void_p
    lib.pickle_free.argtypes = [ctypes.c_void_p]
    lib.pickle_free.restype = None

    if lib.pickle_init() != 0:
        print("pickle_init failed", file=sys.stderr)
        return 1

    total = lib.pickle_add(2, 3)
    name_len = lib.pickle_name_len(b"PickleScript")

    cell = ctypes.c_int64(41)
    before = lib.pickle_bump(ctypes.byref(cell))

    pointer = lib.pickle_greet(b"world")
    greeting = ctypes.string_at(pointer).decode("utf-8")
    lib.pickle_free(pointer)

    print(f"greet={greeting}")
    print(f"add={total}")
    print(f"name_len={name_len}")
    print(f"bump_before={before} cell={cell.value}")

    ok = total == 5 and name_len == 12 and before == 41 and cell.value == 42
    ok = ok and greeting == "hello, world"
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
