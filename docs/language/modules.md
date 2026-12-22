# Modules

A module is a `.pkl` file with an optional `module` declaration. Imports bind names from other files, workspace crates, or installed packages.

## Module declaration

```pkl
module models.user

fn find(id: int) -> string {
    "user-" + str(id)
}
```

The declared path must match the import path. A file at `models/user.pkl` that declares `module models.user` is imported as `models.user`. A mismatch is a compile error:

```text
file .../models/user.pkl declares module `models.user`, not `models`
```

The root file may declare `module main`. A module declaration is optional for a standalone program.

## Imports

Four forms are supported:

```pkl
import { find, User } from models.user
import * from models.user
import models.user as users
import { find as findUser } from models.user
```

| Form | Binds |
| --- | --- |
| `{ a, b }` | The named items |
| `*` | Every public name in the module |
| `path as alias` | The module as a namespace |
| `{ a as b }` | One item under another name |

A braced list may span lines and may end with a trailing comma, so a formatter can wrap a long import:

```pkl
import {
    find,
    User,
} from models.user
```

A namespace import is used as `users.find(...)`. A wildcard import puts names directly in scope.

An enum type is imported as a type name. Its variants are not imported as bare names, even with `*`; write them through the type, such as `Json.JStr("ada")`.

The `public` keyword is accepted on imports and declarations but does not change what is exported. Every top-level name is importable.

## Resolution

For `import { find } from models.user`, the compiler searches:

1. The importing file's directory and each parent directory for `models/user.pkl`.
2. The same directories for a directory `models/user` containing module files.
3. `<current working directory>/src/models/user.pkl`.
4. A workspace crate named `models`, with `user` resolved inside it.
5. An installed package crate named `models`.

The compiler walks upward from the importing file, not from the process working directory. The `<cwd>/src` fallback is the exception.

`std.*`, `compiler.*`, `cli.*`, and `runtime.*` are reserved. A user module cannot shadow them.

## Workspace crates

A `picklescript.toml` may declare workspace members:

```toml
[workspace]
members = [
    { name = "app", path = "app" },
    { name = "shared", path = "shared" },
]
```

A member name becomes a crate root. `import { helper } from shared` resolves to `shared/lib.pkl`, `shared/main.pkl`, or `shared/shared.pkl`, in that order, then to a module inside the directory.

The compiler also reads `.pickle/workspace.toml`, which `pklc install` generates for installed packages. Do not edit that file by hand.

## Package imports

An installed package `vendor/http-client` is importable under the folded package name:

```pkl
import { Client } from http_client
```

The vendor segment is dropped and the package segment is lowercased, with characters other than letters, digits, and `_` replaced by `_`. A package whose name starts with a digit gets a leading `_`.

Package modules are resolved through the generated workspace map. See [Packages](../packages/README.md).

## Cycles and order

Functions may be called before their declaration in the same module. Module import cycles are accepted; the loader resolves declarations across the cycle rather than rejecting it. A cycle of initializers can still produce an uninitialized global at startup, so keep initialization acyclic.

## Next

[Collections](collections.md) covers lists, maps, tuples, and ranges.
