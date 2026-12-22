# Text: strings, formatting, and Unicode

String building, formatting, Unicode, casing, padding, wrapping, templates, and table rendering.

Modules on this page:

- [`std.text.stringbuilder`](#std-text-stringbuilder)
- [`std.text.format`](#std-text-format)
- [`std.text.utf8`](#std-text-utf8)
- [`std.text.unicode`](#std-text-unicode)
- [`std.text.ascii`](#std-text-ascii)
- [`std.text.casing`](#std-text-casing)
- [`std.text.pad`](#std-text-pad)
- [`std.text.wrap`](#std-text-wrap)
- [`std.text.indent`](#std-text-indent)
- [`std.text.template`](#std-text-template)
- [`std.text.html`](#std-text-html)
- [`std.text.slug`](#std-text-slug)
- [`std.text.rot`](#std-text-rot)
- [`std.text.common`](#std-text-common)
- [`std.text.duration`](#std-text-duration)
- [`std.text.table`](#std-text-table)

<a id="std-text-stringbuilder"></a>
## `std.text.stringbuilder`

A mutable UTF-8 byte buffer for building strings without repeated concatenation.

```pkl
import * from std.text.stringbuilder
```

### Example

```pkl
import { builder } from std.text.stringbuilder

fn main() {
    let sb = builder("ab")
    sb.append("-cd")
    println(sb.toString())
}
```

Output:

```text
ab-cd
```

### `class StringBuilder`

A mutable string buffer over raw bytes (the `std.text` string builder). Byte access is scalar-agnostic (`get`/`set` address single bytes; `set` mirrors the compiled `s[i] = v` byte write), and `.str()` materializes the buffer as a string (whose later index writes are copy-on-write at the language level). Configurations such as `StringBuilder("ab")` are chained from an empty builder then `append(...)`.

| Member | Description |
| --- | --- |
| `fn append(s: string)` | Append a whole string's raw bytes. |
| `fn appendByte(b: byte)` | Append one raw byte (does not re-encode). |
| `fn appendCp(cp: int)` | Append one scalar as its UTF-8 sequence. |
| `fn appendChar(c: char)` | Append one `char` (a scalar) as its UTF-8 sequence. |
| `fn appendInt(v: int)` | Append the decimal rendering of an integer. |
| `fn get(i: int) -> byte` | The raw byte at index `i`. |
| `fn set(i: int, v: byte)` | Byte-exact write of raw byte `v` at index `i` (the builder analog of the language's `s[i] = v`). No re-encoding; write at a sequence boundary to keep scalar alignment. |
| `fn length() -> int` | Buffer length in bytes. |
| `fn scalarCount() -> int` | Number of scalars when the buffer contents are decoded (walks with byte-exact offsets). |
| `fn clear()` | Clear the buffer (bytes only). |
| `fn toString() -> string` | Materialize the buffer as a string (`str(List<byte>)` writes the raw bytes verbatim). |

Additional signatures:

| Member |
| --- |
| `constructor()` |
| `var bs: List<byte>` |

### Functions

| Function | Description |
| --- | --- |
| `fn builder(seed: string) -> StringBuilder` | Convenience constructor for an initial string. |


<a id="std-text-format"></a>
## `std.text.format`

Formatting helpers for numbers and strings, including fixed-width and radix forms.

```pkl
import * from std.text.format
```

### Example

```pkl
import { padLeft, repeat, reverse, toHex } from std.text.format

fn main() {
    println(padLeft("7", 3, "0"))
    println(repeat("ab", 2))
    println(reverse("abc"))
    println(toHex(255))
}
```

Output:

```text
007
abab
cba
ff
```

### Functions

| Function | Description |
| --- | --- |
| `fn countChars(s: string) -> int` | Number of scalars in `s` (byte-exact walk; `char` is a scalar). |
| `fn repeat(s: string, count: int) -> string` | `s` repeated `count` times (`""` when `count <= 0`; empty when `s` empty). |
| `fn padLeft(s: string, width: int, fill: string) -> string` | Left-pad `s` with `fill` (a single scalar, typically `" "`) to `width` scalars total. |
| `fn padRight(s: string, width: int, fill: string) -> string` | Right-pad `s` with `fill` (a single scalar) to `width` scalars total. |
| `fn truncate(s: string, n: int) -> string` | The first `n` scalars of `s` (byte-exact; copies to a string boundary). |
| `fn sliceRange(s: string, lo: int, hi: int) -> string` | The bytes of `s` from byte offset `lo` to `hi` as a string; clamped to `[0, len(bytes(s))]` and to `lo <= hi`. |
| `fn tail(s: string, start: int) -> string` | The bytes of `s` from the first scalar boundary at or after `start` to the end, as a string; `""` when `start >= len(bytes(s))`. |
| `fn startsWith(s: string, prefix: string) -> bool` | Whether `s` begins with `prefix` (byte-prefix compare). |
| `fn endsWith(s: string, suffix: string) -> bool` | Whether `s` ends with `suffix` (byte-suffix compare). |
| `fn indexOf(s: string, sub: string) -> int` | Byte offset of the first occurrence of `sub` in `s`, or -1. |
| `fn contains(s: string, sub: string) -> bool` | Whether `s` contains `sub`. |
| `fn reverse(s: string) -> string` | The scalars of `s` in reverse order. |
| `fn toHex(n: int) -> string` | `n` in lowercase hexadecimal; `"0"` for zero; `-` prefix for negatives. |
| `fn fromHex(s: string) -> int` | The int value of a lowercase/uppercase hex string, or -1 on any non-hex digit (`fromHex` is lenient the way `indexOf` is: -1 doubles as sentinel). |


<a id="std-text-utf8"></a>
## `std.text.utf8`

UTF-8 encoding, decoding, and scalar-width helpers.

```pkl
import * from std.text.utf8
```

### Functions

| Function | Description |
| --- | --- |
| `fn cpLen(b0: int) -> int` | UTF-8 byte length of the scalar whose leading byte is `b0` (1..=4). The encoding length is a pure function of the leading byte's top bits. |
| `fn isScalar(cp: int) -> bool` | Whether `cp` is a valid Unicode scalar value (no surrogates, in range). |
| `fn nextOffset(bs: List<byte>, i: int) -> int` | Byte-exact offset of the scalar following the one at `i` (`i` is the start offset of a valid sequence in `bs`). |
| `fn scalarCount(bs: List<byte>) -> int` | Number of scalars in `bs` (walks with byte-exact offsets). |
| `fn hexVal(b: int) -> int` | Hex digit value of `b`, or -1 when it is not a hex digit. |
| `fn isHex(b: int) -> bool` | Whether `b` is an ASCII hex digit. |
| `fn parseUnicodeEscape(hex: string) -> int?` | Parse a `\u{...}` escape body (the hex digits between the braces); `none` on invalid hex digits, overflow beyond `0x10FFFF`, or surrogate code points. |
| `fn validContBytes(bs: List<byte>, i: int, l: int) -> bool` | Validate the continuation bytes of a multi-byte sequence: each must carry the `10xxxxxx` mask. |
| `fn decodeCp(bs: List<byte>, i: int) -> int?` | Decode the scalar starting at byte offset `i` of `bs`; `none` on a short, malformed (bad leading/continuation mask), overlong, or surrogate sequence. |
| `fn decodeStr(s: string, i: int) -> int?` | Decode the scalar starting at byte offset `i` of string `s` (bytes of the string); `none` on an invalid sequence or out-of-range offset. |
| `fn encodeCp(cp: int) -> List<byte>` | The UTF-8 byte sequence for a scalar code point. Values outside the scalar range (including surrogates) encode as the three-byte replacement-marker sequence `EF BF BD` (U+FFFD). |
| `fn encodeCpStr(cp: int) -> string` | The string containing the UTF-8 encoding of one scalar (empty string side effects avoided: `str(List<byte>)` writes the raw bytes). |
| `fn unicodeEscapeStr(hex: string) -> string` | The string shape of a `\u{...}`-style escape body (the hex digits between the braces): the encoded scalar string, or the replacement character when the body is invalid. |


<a id="std-text-unicode"></a>
## `std.text.unicode`

Unicode scalar classification, width, and case mapping over UTF-8 text.

```pkl
import * from std.text.unicode
```

### Functions

| Function | Description |
| --- | --- |
| `fn isCont(b: int) -> bool` | Whether `i` is a continuation byte (`10xxxxxx`). |
| `fn validAt(bs: List<byte>, i: int) -> bool` | Whether the UTF-8 sequence starting at `i` in `bs` is well formed. |
| `fn isValid(s: string) -> bool` | Whether `s` is well-formed UTF-8. |
| `fn cpAt(bs: List<byte>, i: int) -> int` | The scalar at byte offset `i` of `bs`, or U+FFFD for a malformed sequence. |
| `fn lenAt(bs: List<byte>, i: int) -> int` | The byte length of the scalar at `i` (`1` for a malformed sequence). |
| `fn scalars(s: string) -> List<int>` | The code points of `s` in order; each malformed byte becomes U+FFFD. |
| `fn fromScalars(cps: List<int>) -> string` | The string for a list of code points; values outside the scalar range (including surrogates) encode as U+FFFD. |
| `fn scalarCount(s: string) -> int` | The number of scalars in `s` (malformed bytes count once each). |
| `fn charAt(s: string, i: int) -> int?` | The scalar at scalar index `i`; `none` when `i` is out of range. |
| `fn sliceBytes(s: string, lo: int, hi: int) -> string` | The byte slice `[lo, hi)` of `s`, clamped. |
| `fn sliceScalars(s: string, start: int, end: int) -> string?` | The substring from scalar index `start` (inclusive) to `end` (exclusive); `none` when the range is negative, reversed, or past the end. |
| `fn isDigit(cp: int) -> bool` | Whether `cp` is an ASCII digit. |
| `fn isAsciiAlpha(cp: int) -> bool` | Whether `cp` is an ASCII letter. |
| `fn isAscii(cp: int) -> bool` | Whether `cp` is ASCII: a letter, digit, or punctuation/space below U+0080. |
| `fn isSpace(cp: int) -> bool` | Whether `cp` is whitespace: the ASCII controls, U+0085, U+00A0, and the Zs/Zl/Zp separators. |
| `fn isLetter(cp: int) -> bool` | Whether `cp` is a letter in ASCII, Latin-1, Latin Extended, Greek, Cyrillic, Armenian, Hebrew, Arabic, Devanagari, kana, CJK, or Hangul. |
| `fn isAlnum(cp: int) -> bool` | Whether `cp` is a letter or an ASCII digit. |
| `fn upperOf(cp: int) -> int` | The simple uppercase mapping of `cp` (ASCII, Latin-1, Greek, Cyrillic); `cp` itself when there is none. |
| `fn lowerOf(cp: int) -> int` | The simple lowercase mapping of `cp` (ASCII, Latin-1, Greek, Cyrillic); `cp` itself when there is none. |
| `fn isUpper(cp: int) -> bool` | Whether `cp` is an uppercase letter in this module's coverage: it has a lowercase mapping and no uppercase one. |
| `fn isLower(cp: int) -> bool` | Whether `cp` is a lowercase letter in this module's coverage: it has an uppercase mapping and no lowercase one. |
| `fn toUpper(s: string) -> string` | `s` with every covered scalar uppercased; other bytes pass through. |
| `fn toLower(s: string) -> string` | `s` with every covered scalar lowercased; other bytes pass through. |
| `fn isCombining(cp: int) -> bool` | Whether `cp` is a combining mark (zero display width). |
| `fn isWide(cp: int) -> bool` | Whether `cp` is rendered double width (CJK, Hangul, fullwidth forms, and the emoji blocks). |
| `fn charWidth(cp: int) -> int` | The terminal cell width of one scalar: 0 for controls and combining marks, 2 for wide characters, 1 otherwise. |
| `fn displayWidth(s: string) -> int` | The terminal cell width of `s` (malformed bytes count as U+FFFD, width 1). |
| `fn truncateToWidth(s: string, maxWidth: int) -> string` | The longest prefix of `s` whose display width is at most `maxWidth`; never splits a scalar. An empty string when `maxWidth` is not positive. |
| `fn indexOfScalar(s: string, needle: int) -> int` | The scalar index of the first occurrence of `needle` in `s`, or -1. |


<a id="std-text-ascii"></a>
## `std.text.ascii`

ASCII byte-class predicates and case conversion.

```pkl
import * from std.text.ascii
```

### Functions

| Function | Description |
| --- | --- |
| `fn isAsciiByte(b: byte) -> bool` | `true` if `b` is an ASCII byte (0x00-0x7F). |
| `fn isDigitByte(b: byte) -> bool` | `true` if `b` is an ASCII digit '0'-'9'. |
| `fn isUpperByte(b: byte) -> bool` | `true` if `b` is an ASCII uppercase letter 'A'-'Z'. |
| `fn isLowerByte(b: byte) -> bool` | `true` if `b` is an ASCII lowercase letter 'a'-'z'. |
| `fn isAlphaByte(b: byte) -> bool` | `true` if `b` is an ASCII letter 'A'-'Z' or 'a'-'z'. |
| `fn isAlnumByte(b: byte) -> bool` | `true` if `b` is an ASCII letter or digit. |
| `fn isSpaceByte(b: byte) -> bool` | `true` if `b` is an ASCII whitespace byte. |
| `fn toLowerByte(b: byte) -> byte` | Convert an ASCII uppercase letter to lowercase; other bytes unchanged. |
| `fn toUpperByte(b: byte) -> byte` | Convert an ASCII lowercase letter to uppercase; other bytes unchanged. |
| `fn isAscii(s: string) -> bool` | `true` if `s` is non-empty and every byte is ASCII. |
| `fn isDigit(s: string) -> bool` | `true` if `s` is non-empty and every byte is an ASCII digit. |
| `fn isAlpha(s: string) -> bool` | `true` if `s` is non-empty and every byte is an ASCII letter. |
| `fn isAlnum(s: string) -> bool` | `true` if `s` is non-empty and every byte is an ASCII letter or digit. |
| `fn isUpper(s: string) -> bool` | `true` if `s` is non-empty and every byte is an ASCII uppercase letter. |
| `fn isLower(s: string) -> bool` | `true` if `s` is non-empty and every byte is an ASCII lowercase letter. |
| `fn isSpace(s: string) -> bool` | `true` if `s` is non-empty and every byte is ASCII whitespace. |
| `fn toLower(s: string) -> string` | `s` with every ASCII uppercase letter converted to lowercase. |
| `fn toUpper(s: string) -> string` | `s` with every ASCII lowercase letter converted to uppercase. |


<a id="std-text-casing"></a>
## `std.text.casing`

Convert identifiers between snake_case, kebab-case, camelCase, PascalCase, CONSTANT_CASE, and Title Case.

```pkl
import * from std.text.casing
```

### Example

```pkl
import { toSnake, toCamel, toPascal } from std.text.casing

fn main() {
    println(toSnake("helloWorld"))
    println(toCamel("hello_world"))
    println(toPascal("hello-world"))
}
```

Output:

```text
hello_world
helloWorld
HelloWorld
```

### Functions

| Function | Description |
| --- | --- |
| `fn splitWords(text: string) -> List<string>` | Split `text` into words at separators and case boundaries. |
| `fn joinLower(words: List<string>, sep: string) -> string` | `words` joined by `sep`, each word lowercased. |
| `fn joinUpper(words: List<string>, sep: string) -> string` | `words` joined by `sep`, each word uppercased. |
| `fn joinCapitalized(words: List<string>, sep: string) -> string` | `words` joined by `sep`, each word capitalized (`fooBar` -> `FooBar`). |
| `fn toSnake(text: string) -> string` | `foo_bar_baz` |
| `fn toKebab(text: string) -> string` | `foo-bar-baz` |
| `fn toConstant(text: string) -> string` | `FOO_BAR_BAZ` |
| `fn toCamel(text: string) -> string` | `fooBarBaz` (the first word keeps its lowercase form) |
| `fn toPascal(text: string) -> string` | `FooBarBaz` |
| `fn toTitle(text: string) -> string` | `Foo Bar Baz` |
| `fn equalsIgnoreCase(a: string, b: string) -> bool` | ASCII case-insensitive equality. |
| `fn capitalize(word: string) -> string` | Lowercase the ASCII letters of `word` and uppercase its first byte when it is an ASCII letter (a leading digit or non-ASCII byte is left alone, so `2fa` -> `2fa` and `über` -> `über`). |
| `fn lowerAscii(s: string) -> string` | Lowercase ASCII `A`-`Z`; other bytes pass through. |
| `fn upperAscii(s: string) -> string` | Uppercase ASCII `a`-`z`; other bytes pass through. |
| `fn isBoundary(bs: List<byte>, i: int) -> bool` | Whether a new word starts at byte `i` inside the current run. A non-ASCII byte counts as a lowercase letter for the boundary rule, so `caféBar` splits into `café\|Bar`. |

Additional signatures:

| Function |
| --- |
| `fn joinAs(words: List<string>, sep: string, upper: bool) -> string` |
| `fn isWordByte(b: int) -> bool` |
| `fn isUpper(b: int) -> bool` |
| `fn isLower(b: int) -> bool` |
| `fn isDigit(b: int) -> bool` |
| `fn sliceOf(bs: List<byte>, lo: int, hi: int) -> string` |


<a id="std-text-pad"></a>
## `std.text.pad`

Pad, align, and truncate text to a fixed width.

```pkl
import * from std.text.pad
```

### Functions

| Function | Description |
| --- | --- |
| `fn fillByte(fill: string) -> byte` | The first byte of `fill`, or a space when `fill` is empty. |
| `fn padLeft(text: string, width: int, fill: string) -> string` | `text` widened on the left with `fill` to `width` bytes. |
| `fn padRight(text: string, width: int, fill: string) -> string` | `text` widened on the right with `fill` to `width` bytes. |
| `fn padCenter(text: string, width: int, fill: string) -> string` | `text` centered in `width` bytes (an odd extra fill byte goes on the right). |
| `fn sliceOf(bs: List<byte>, lo: int, hi: int) -> string` | The bytes `bs[lo..hi)` as a string. |
| `fn ellipsisPrefix(ellipsis: string, count: int) -> string` | The first `count` bytes of `ellipsis` (at most the whole ellipsis). |
| `fn truncateRight(text: string, width: int, ellipsis: string) -> string` | `text` cut to `width` bytes, keeping the start and appending `ellipsis`. |
| `fn truncateLeft(text: string, width: int, ellipsis: string) -> string` | `text` cut to `width` bytes, keeping the end and prepending `ellipsis`. |
| `fn truncateMiddle(text: string, width: int, ellipsis: string) -> string` | `text` cut to `width` bytes, keeping both ends with `ellipsis` between them (the head gets the odd extra byte). |
| `fn fitRight(text: string, width: int, fill: string, ellipsis: string) -> string` | `text` padded on the right or truncated from the right to exactly `width` bytes (so `len(bytes(fitRight(...))) == width` for a positive width). |
| `fn fitLeft(text: string, width: int, fill: string, ellipsis: string) -> string` | `text` padded on the left or truncated from the left to exactly `width` bytes. |


<a id="std-text-wrap"></a>
## `std.text.wrap`

Greedy word wrapping over Unicode scalars.

```pkl
import * from std.text.wrap
```

### Functions

| Function | Description |
| --- | --- |
| `fn isSpace(b: int) -> bool` | Whether `b` is ASCII whitespace. |
| `fn widthOf(s: string) -> int` | The scalars of `s` (used for display-ish widths). |
| `fn words(text: string) -> List<string>` | Split `text` into non-empty words on runs of ASCII whitespace. |
| `fn wrapLine(line: string, width: int) -> List<string>` | Wrap one line (no LF expected) to at most `width` scalars, breaking only between words. A word longer than the width is kept whole. `width` below 1 is treated as 1. An empty or whitespace-only line yields `[""]`. |
| `fn wrap(text: string, width: int) -> List<string>` | Wrap every LF-delimited line of `text`; the result is one flat list of output lines (source line boundaries are preserved as breaks). |
| `fn wrapIndentedLine(line: string, width: int, first: string, rest: string) -> List<string>` | Wrap one line with a `first` prefix on its first output line and `rest` on continuations. The prefix counts against `width`; the effective body width is at least 1. An empty line still yields the `first` prefix. |
| `fn wrapIndented(text: string, width: int, first: string, rest: string) -> List<string>` | Like `wrap`, with a hanging indent: `first` prefixes each source line's first output line and `rest` prefixes its continuations. |
| `fn fill(text: string, width: int) -> string` | `wrap` joined with LF (no trailing newline). Empty input stays empty. |
| `fn unwrap(text: string) -> string` | Collapse every run of whitespace (including newlines) to one space and trim the ends. |


<a id="std-text-indent"></a>
## `std.text.indent`

Add, remove, and normalize leading whitespace on lines.

```pkl
import * from std.text.indent
```

### Functions

| Function | Description |
| --- | --- |
| `fn splitLines(text: string) -> List<string>` | The lines of `text`, split on `\n` and keeping empty fields. |
| `fn sliceOf(bs: List<byte>, lo: int, hi: int) -> string` | The bytes `bs[lo..hi)` as a string. |
| `fn joinLines(lines: List<string>) -> string` | The lines joined with `\n`. |
| `fn isIndentByte(b: byte) -> bool` | Whether `b` is an indentation byte (space or tab). |
| `fn isBlank(line: string) -> bool` | Whether `line` holds nothing but indentation (an optional trailing `\r`). |
| `fn leadingWs(line: string) -> string` | The leading spaces and tabs of `line`. |
| `fn commonPrefix(a: string, b: string) -> string` | The longest common prefix of `a` and `b`. |
| `fn withoutPrefix(line: string, prefix: string) -> string` | `line` without the leading `prefix` (returns `line` if it does not start with it). |
| `fn indent(text: string, prefix: string) -> string` | `text` with `prefix` added to every non-blank line. |
| `fn indentSpaces(text: string, count: int) -> string` | `text` indented by `count` spaces on every non-blank line. |
| `fn spaces(count: int) -> string` | `count` spaces as a string (an empty string for a non-positive count). |
| `fn margin(text: string) -> string` | The longest leading whitespace prefix shared by every non-blank line. |
| `fn dedent(text: string) -> string` | `text` with the common leading margin removed from every line; lines that are nothing but whitespace become empty. |
| `fn trimBlankLines(text: string) -> string` | `text` without blank lines at either end. |
| `fn stripIndent(text: string) -> string` | `dedent(text)` without blank lines at either end. |
| `fn reindent(text: string, prefix: string) -> string` | `dedent(text)` with `prefix` added to every non-blank line. |


<a id="std-text-template"></a>
## `std.text.template`

Minimal `{name}` placeholder templates.

```pkl
import * from std.text.template
```

### Functions

| Function | Description |
| --- | --- |
| `fn isPad(b: int) -> bool` | Whether `b` is a space or tab (placeholder padding). |
| `fn trimPads(s: string) -> string` | Trim spaces/tabs from both ends of `s`. |
| `fn sliceStr(bs: List<byte>, lo: int, hi: int) -> string` | The bytes of `bs[lo..hi)` as a string. |
| `fn findClose(bs: List<byte>, start: int) -> int` | Index of the first `}` at or after `start`, or -1. |
| `fn isName(name: string) -> bool` | Whether `name` is a usable placeholder body (non-empty, no nested `{`). |
| `fn pushStr(out: List<byte>, s: string)` | Append the bytes of `s` to `out`. |
| `fn render(tpl: string, vars: Map<string, string>) -> string` | Render `tpl`, substituting `{key}` from `vars`. Unknown names and an unclosed brace stay literal; a `{` that does not open a valid placeholder is ordinary text, so surrounding prose is preserved. |
| `fn renderStrict(tpl: string, vars: Map<string, string>) -> string?` | Like `render` but `none` when a placeholder names a key absent from `vars`. Unclosed and malformed braces stay literal, exactly as in `render`. |


<a id="std-text-html"></a>
## `std.text.html`

Escape HTML text, decode entities, and strip tags.

```pkl
import * from std.text.html
```

### Functions

| Function | Description |
| --- | --- |
| `fn escape(text: string) -> string` | `text` with `&`, `<`, `>`, `"`, and `'` replaced by HTML entities. |
| `fn sliceOf(bs: List<byte>, lo: int, hi: int) -> string` | The bytes `bs[lo..hi)` as a string. |
| `fn parseNumber(bs: List<byte>, lo: int, hi: int, radix: int) -> int` | The decimal or hex number in `bs[lo..hi)`, or `-1` when it is invalid or beyond `0x10FFFF`. |
| `fn decodeBody(bs: List<byte>, lo: int, hi: int) -> string?` | The text for entity body `body` (without `&` and `;`), or `none`. |
| `fn unescape(text: string) -> string?` | `text` with HTML entities decoded, or `none` when any entity is malformed. |
| `fn isEscaped(text: string) -> bool` | Whether `text` decodes cleanly with `unescape`. |
| `fn stripTags(text: string) -> string` | `text` with every `<...>` span removed; an unterminated `<` is kept. |


<a id="std-text-slug"></a>
## `std.text.slug`

Build URL slugs and fold text to ASCII.

```pkl
import * from std.text.slug
```

### Functions

| Function | Description |
| --- | --- |
| `fn asciiChar(cp: int) -> string` | The one-byte ASCII string for `cp` (which must be ASCII). |
| `fn latin1Ascii(cp: int) -> string` | The ASCII mapping of a Latin-1 supplement scalar, or the empty string when it has none. |
| `fn latinExtAscii(cp: int) -> string` | The ASCII mapping of a Latin Extended-A scalar, or the empty string when it has none. |
| `fn asciiOf(cp: int) -> string` | The lowercase ASCII form of `cp`, or the empty string when `cp` has no mapping (and therefore acts as a word separator). |
| `fn slugWords(s: string) -> List<string>` | The ASCII-folded words of `s`, in order. Every run of unmapped scalars is a separator, so no word is empty. |
| `fn joinWords(words: List<string>, sep: string) -> string` | The words of `s` joined by `sep`. |
| `fn asciiFold(s: string) -> string` | `s` transliterated to lowercase ASCII words separated by single spaces. |
| `fn slugify(s: string) -> string` | A URL slug: `s` transliterated to lowercase ASCII words joined by `-`. |
| `fn slugifyWith(s: string, sep: string) -> string` | A URL slug with a custom separator. |
| `fn isSlug(s: string) -> bool` | Whether `s` is already a slug: non-empty, only `a-z`, `0-9`, and `-`, with no leading, trailing, or doubled hyphen. |


<a id="std-text-rot"></a>
## `std.text.rot`

ASCII Caesar and ROT-n letter shifts.

```pkl
import * from std.text.rot
```

### Functions

| Function | Description |
| --- | --- |
| `fn mod26(n: int) -> int` | `n mod 26` in the range 0-25. |
| `fn caesar(text: string, shift: int) -> string` | Shift ASCII letters in `text` by `shift` positions, preserving case. |
| `fn rot13(text: string) -> string` | Rotate ASCII letters by 13 positions (ROT13). |


<a id="std-text-common"></a>
## `std.text.common`

Find common byte prefixes and suffixes.

```pkl
import * from std.text.common
```

### Functions

| Function | Description |
| --- | --- |
| `fn prefixLen(a: string, b: string) -> int` | The number of leading bytes shared by `a` and `b`. |
| `fn prefix(a: string, b: string) -> string` | The longest common leading byte sequence of `a` and `b`. |
| `fn suffixLen(a: string, b: string) -> int` | The number of trailing bytes shared by `a` and `b`. |
| `fn suffix(a: string, b: string) -> string` | The longest common trailing byte sequence of `a` and `b`. |
| `fn longestPrefix(xs: List<string>) -> string` | The longest common leading byte sequence shared by every string in `xs`. Returns `""` for an empty list. |
| `fn longestSuffix(xs: List<string>) -> string` | The longest common trailing byte sequence shared by every string in `xs`. Returns `""` for an empty list. |


<a id="std-text-duration"></a>
## `std.text.duration`

Parse and render compact durations such as `1h30m`.

```pkl
import * from std.text.duration
```

### Functions

| Function | Description |
| --- | --- |
| `fn unitSeconds() -> List<int>` | Seconds in each supported unit, largest first. |
| `fn unitLetters() -> List<string>` | Unit letters matching `unitSeconds`. |
| `fn secondsOf(b: byte) -> int` | The seconds value of unit byte `b`, or `0` when it is not a unit. |
| `fn parse(text: string) -> int?` | The number of seconds described by `text`, or `none` when it is malformed. |
| `fn describe(seconds: int) -> string` | The canonical compact spelling of `seconds` (for example `1h30m`). |
| `fn isValid(text: string) -> bool` | Whether `text` parses as a duration. |


<a id="std-text-table"></a>
## `std.text.table`

Render aligned text tables with cell-accurate widths.

```pkl
import * from std.text.table
```

### `enum Align`

How a cell is padded inside its column.

| Variant |
| --- |
| `AlignLeft` |
| `AlignRight` |
| `AlignCenter` |

### Functions

| Function | Description |
| --- | --- |
| `fn emptyInts() -> List<int>` | A typed empty column-width list. |
| `fn emptyAligns() -> List<Align>` | A typed empty alignment list. |
| `fn spaces(n: int) -> string` | `n` spaces. |
| `fn cellAt(row: List<string>, i: int) -> string` | Cell `i` of `row`, or the empty string when the row is short. |
| `fn columnCount(headers: List<string>, rows: List<List<string>>) -> int` | The number of columns: the longest of the header and the rows. |
| `fn widthsOf(headers: List<string>, rows: List<List<string>>) -> List<int>` | The display width of every column. |
| `fn alignAt(aligns: List<Align>, i: int) -> Align` | The alignment for column `i`: `aligns[i]` when present, else left. |
| `fn padTo(s: string, width: int, a: Align) -> string` | Pad `s` to `width` cells according to `a`; never truncates. |
| `fn rtrimSpaces(s: string) -> string` | Remove trailing spaces from `s`. |
| `fn lineOf(row: List<string>, widths: List<int>, aligns: List<Align>, gap: string) -> string` | One row rendered with `gap` between columns and no outer borders. |
| `fn render(headers: List<string>, rows: List<List<string>>) -> string` | A left-aligned header row plus the data rows, two spaces between columns. |
| `fn renderAligned(headers: List<string>, rows: List<List<string>>, aligns: List<Align>) -> string` | Like `render`, but with per-column alignment. |
| `fn ruleLine(widths: List<int>) -> string` | A dashed rule under the header. Each column contributes `-` per cell. |
| `fn renderSeparator(headers: List<string>, rows: List<List<string>>) -> string` | `render` with a dashed rule between the header and the data rows. |
| `fn renderSeparatorAligned(headers: List<string>, rows: List<List<string>>, aligns: List<Align>) -> string` | `renderSeparator` with per-column alignment. |
| `fn borderLine(widths: List<int>) -> string` | A `+---+---+` junction line for the bordered renderer. |
| `fn borderedRow(row: List<string>, widths: List<int>) -> string` | One row of the bordered renderer, using left alignment. |
| `fn renderBordered(headers: List<string>, rows: List<List<string>>) -> string` | A fully bordered table: top rule, header, rule, rows, bottom rule. |

