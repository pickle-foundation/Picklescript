# Strings

A `string` is an immutable UTF-8 byte sequence. Most operations are byte-indexed, not scalar-indexed, and the standard library provides separate helpers when scalar semantics are needed.

## Representation

`len(s)` returns the byte length. `s[i]` returns the byte at index `i` as a `byte`. Indexing a multibyte scalar yields one of its UTF-8 bytes, not the scalar.

```pkl
let s = "héllo"
println(str(len(s)))
println(str(s[1] as int))
println(str(s.chars().len()))
println(s.chars()[1])
```

Output:

```text
6
195
5
é
```

`chars()` returns a `List<string>` of single-scalar strings. It allocates a new list. Use it for scalar iteration; use byte indexing for byte streams.

## Literals and interpolation

Strings support `\n`, `\t`, `\r`, `\\`, `\"`, `\{`, `\}`, `\0`, and `\u{...}` escapes. Interpolation uses braces:

```pkl
let name = "pickle"
println("hello, {name}")
println("2 + 2 = {2 + 2}")
```

A literal brace is doubled: `{{` and `}}`. A raw string `r"..."` disables escapes and interpolation. A multiline string uses three quotes and preserves indentation and newlines exactly. See [Syntax](syntax.md).

The commonest way to hit this is a comparison against serialized JSON. `if (text != "{}")` starts an interpolation, and an empty one is an error, so write `r"{}"` or `"\{\}"`. Strings that contain only `{`, `}`, `/{`, or `?}` need the same treatment.

## Methods

| Signature | Behavior |
| --- | --- |
| `len() -> int` | Byte length |
| `isEmpty() -> bool` | True when length is zero |
| `contains(needle: string) -> bool` | Substring search |
| `startsWith(prefix: string) -> bool` | Prefix test |
| `endsWith(suffix: string) -> bool` | Suffix test |
| `indexOf(needle: string) -> int?` | First byte offset or `none` |
| `lastIndexOf(needle: string) -> int?` | Last byte offset or `none` |
| `count(needle: string) -> int` | Non-overlapping occurrences |
| `substring(start: int, end: int) -> string` | Byte range, half-open |
| `trim() -> string` | Strip leading and trailing ASCII whitespace |
| `trimStart() -> string`, `trimEnd() -> string` | Strip one side |
| `toUpper() -> string`, `toLower() -> string` | ASCII case mapping |
| `replace(old: string, new: string) -> string` | Replace every occurrence |
| `replaceFirst(old: string, new: string) -> string` | Replace the first occurrence |
| `split(sep: string) -> List<string>` | Split on a separator |
| `splitLines() -> List<string>` | Split on line breaks |
| `splitWhitespace() -> List<string>` | Split on runs of whitespace |
| `repeat(n: int) -> string` | Concatenate `n` copies |
| `padStart(width: int, fill: string) -> string` | Left pad to a byte width |
| `padEnd(width: int, fill: string) -> string` | Right pad to a byte width |
| `chars() -> List<string>` | One string per Unicode scalar |
| `stripPrefix(prefix: string) -> string?` | Remove a prefix if present |
| `stripSuffix(suffix: string) -> string?` | Remove a suffix if present |

`toUpper` and `toLower` map ASCII letters only. A non-ASCII scalar such as `é` is unchanged; use `std.text.casing` or `std.text.unicode` for Unicode-aware case mapping.

`substring` uses byte offsets. A range that splits a multibyte scalar produces an invalid UTF-8 string. Prefer scalar offsets from `chars()` or the helpers in `std.text.utf8` when the input may be non-ASCII.

## Comparison

`==` and `!=` compare bytes. `<`, `<=`, `>`, and `>=` compare lexicographically by byte value:

```pkl
println(str("abc" < "abd"))
println(str("abc" == "abc"))
```

Output:

```text
true
true
```

There is no culture-aware collation.

## Conversion

`bytes(s)` returns a `List<byte>` copy. `str(byteList)` decodes a `List<byte>` as UTF-8:

```pkl
let raw = bytes("abc")
println(str(raw))
println(str(len(raw)))
```

Output:

```text
abc
3
```

`str` also converts `int`, `float`, `bool`, and `char`. It does not accept a `string`, class, struct, enum, list of other element types, or map. Use `format` or a method to render those.

`format` uses `%s` placeholders and converts each argument:

```pkl
println(format("%s + %s = %s", 2, 3, 5))
```

Output:

```text
2 + 3 = 5
```

## Text modules

The standard library adds higher-level text handling:

| Module | Purpose |
| --- | --- |
| `std.text.format` | `format`, padding, truncation, repetition |
| `std.text.stringbuilder` | Mutable string builder |
| `std.text.utf8` | Scalar decoding, encoding, validation |
| `std.text.ascii` | ASCII classification and conversion |
| `std.text.casing` | Case conversion helpers |
| `std.text.unicode` | Unicode category and property helpers |
| `std.text.regex` | Regular expressions |
| `std.text.search` | Substring and pattern search |
| `std.text.words` | Word splitting and counting |
| `std.text.wrap` | Line wrapping |
| `std.text.indent` | Indentation adjustment |
| `std.text.table` | Aligned text tables |
| `std.text.template` | Template substitution |
| `std.text.diff`, `std.text.lcs`, `std.text.levenshtein`, `std.text.hamming` | Comparison and distance |
| `std.text.ngram`, `std.text.slug`, `std.text.rot`, `std.text.dice` | Analysis and transforms |
| `std.text.html`, `std.text.xml` | Markup helpers |

See the [standard library](../stdlib/README.md) for signatures.

## Next

[Concurrency](concurrency.md) covers tasks and shared state.
