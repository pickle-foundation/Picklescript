# Projects

A PickleScript program can be a single file. As it grows, split it into modules and optionally add a package manifest.

## Create a source folder

```text
pklc new hello
```

This creates `hello/main.pkl`:

```pkl
module hello

fn main() {
    println("Hello from hello!")
}
```

It also writes a `hello/picklescript.toml`, so the package commands work in the new folder right away:

```toml
[package]
name = "your-vendor/hello"
version = "0.1.0"
# Replace your-vendor with your registry vendor before publishing.

[registry]
default = "https://picklescript.xyz/api"
public_keys = ["3f75b907a8c0d524c1f6f4d07a71633a624c1b332e5234724984e4c06cc0edd3"]
```

The package name is a clearly marked placeholder with the required `vendor/package` shape, and the default registry public key is pinned so signed package installs work immediately. The folder can be run and built immediately:

```text
pklc run hello/main.pkl
```

Project names must be valid module identifiers: letters, digits, and underscores, not starting with a digit. `pklc new` refuses a name that is already a directory.

## A typical layout

```text
myapp/
  main.pkl
  util.pkl
  models/
    user.pkl
  tests/
    app_test.pkl
```

The entry file can be anywhere. Build and run commands take its path:

```text
pklc run myapp/main.pkl
pklc build myapp/main.pkl
```

## Modules and imports

A file may start with a module declaration. The path must match how other files import it.

`myapp/util.pkl`:

```pkl
module util

fn double(n: int) -> int {
    n * 2
}

const LABEL: string = "double"
```

`myapp/main.pkl`:

```pkl
module main

import { double, LABEL } from util

fn main() {
    println(LABEL + ": " + str(double(3)))
}
```

Output:

```text
double: 6
```

Import the whole module with `*`:

```pkl
import * from util
```

Give a module an alias:

```pkl
import models.user as users
```

The alias becomes the namespace for its public names, so a function `find` is called as `users.find(...)`. Individual items can also be aliased:

```pkl
import { find as findUser } from models.user
```

### How imports are resolved

For an import such as `import { double } from util`, the compiler searches:

1. The importing file's directory, then each parent directory, for `util.pkl`.
2. The same directories for a directory named `util` that contains module files.
3. `<current working directory>/src/util.pkl`.
4. A workspace crate whose name is the first path segment.

A dotted path such as `models.user` becomes `models/user.pkl`. A file that declares `module models.user` must be imported as `models.user`; a mismatch is a compile error.

`std.*` names are resolved from the compiler's embedded standard library image in a release build, or from the checkout's `stdlib/` in a source build. User modules cannot shadow `std`, `compiler`, `cli`, or `runtime`.

## Package projects

The package manager treats the nearest ancestor directory with a `picklescript.toml` as the project root. A minimal manifest:

```toml
[package]
name = "acme/tools"
version = "0.1.0"
```

The name is `vendor/package`, with exactly one slash. The version is a three-part semantic version. Add dependencies under `[dependencies]`:

```toml
[dependencies]
"acme/json" = "1.2.0"
"acme/cli" = ">=0.3.0"
```

See [Packages](../packages/README.md) for the full manifest, lockfile, and registry behavior.

## Tests

Test files live under `tests/` and end in `_test.pkl`:

```text
myapp/tests/app_test.pkl
```

Run every test below the current project:

```text
pklc test
```

Or point at a file or directory:

```text
pklc test myapp/tests/app_test.pkl
pklc test myapp/tests
```

`pklc test` builds a native harness for the host: PE/COFF on Windows x64 and ELF on Linux x86-64 or Linux AArch64. It runs on every supported target. `*_win.pkl` fixtures run on Windows; a Linux compiler reports them as skipped.

## Generated directories

| Path | Purpose |
| --- | --- |
| `.pickle/packages` | Installed dependencies, by default |
| `.pickle/cache` | Registry download cache |
| `.pickle/registry` | Registry metadata cache |
| `.pickle/workspace.toml` | Generated crate map for installed packages |
| `.pickle/test` | Cached test harnesses |
| `picklescript.lock` | Resolved dependency versions and digests |

Add `.pickle/` to version control ignore rules. Commit `picklescript.toml` and `picklescript.lock`.

## Next

[Command line](cli.md)
