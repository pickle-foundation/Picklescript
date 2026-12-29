# Deprecated declarations

Mark a function, method, constructor, type, constant, or field with `#[deprecated]` to warn at every use:

```pkl
#[deprecated("use connectTls instead", since: "0.4.3")]
fn legacyConnect(host: string) -> string {
    host
}

fn main() {
    println(legacyConnect("example.com"))
}
```

The compiler prints `warning[W0400]` with the use location. A message string becomes a note, and `since: "..."` adds a note naming the version. Both are optional:

```pkl
#[deprecated] fn old() {}
#[deprecated("use new")] fn old2() {}
#[deprecated("use new", since: "0.4.3")] fn old3() {}
#[deprecated(since: "0.4.3")] fn old4() {}
```

A deprecated declaration does not warn about calls it makes to other deprecated declarations inside its own body, so migration wrappers stay quiet. Uses from normal code still warn. Fields can also be marked with `#[deprecated]`; fields of a deprecated type and enum variants are covered by deprecating the type.

On every compile command, `--deny-deprecated` promotes these warnings to errors:

```text
pklc check --deny-deprecated program.pkl
pklc build --deny-deprecated program.pkl -o program.exe
pklc run --deny-deprecated program.pkl
pklc test --deny-deprecated tests/program_test.pkl
```

With the flag, the diagnostic is `error[W0400]` and compilation fails. Malformed attributes, such as a non-string message or `since:` value, are rejected at check time.
