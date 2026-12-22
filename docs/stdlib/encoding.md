# Encoding and configuration formats

Encode and decode data for storage and transport, and parse common configuration formats.

Modules on this page:

- [`std.encoding.base64`](#std-encoding-base64)
- [`std.encoding.base32`](#std-encoding-base32)
- [`std.encoding.base58`](#std-encoding-base58)
- [`std.encoding.base85`](#std-encoding-base85)
- [`std.encoding.hex`](#std-encoding-hex)
- [`std.encoding.url`](#std-encoding-url)
- [`std.encoding.csv`](#std-encoding-csv)
- [`std.encoding.toml`](#std-encoding-toml)
- [`std.encoding.yaml`](#std-encoding-yaml)
- [`std.encoding.xml`](#std-encoding-xml)

<a id="std-encoding-base64"></a>
## `std.encoding.base64`

Base64 encoding and decoding, including URL-safe and unpadded forms.

```pkl
import * from std.encoding.base64
```

### Example

```pkl
import { encodeString, decodeString } from std.encoding.base64

fn main() {
    println(encodeString("pickle"))
    println(decodeString("cGlja2xl").unwrapOr("?"))
}
```

Output:

```text
cGlja2xl
pickle
```

### Constants

| Name | Type |
| --- | --- |
| `STD_ALPHABET` | `string` |
| `URL_ALPHABET` | `string` |

### Functions

| Function | Description |
| --- | --- |
| `fn encode(data: List<byte>) -> string` | Encode `data` with the standard alphabet and `=` padding. |
| `fn encodeUrl(data: List<byte>) -> string` | Encode `data` with the URL-safe alphabet (`-`, `_`) and no padding. |
| `fn decode(text: string) -> List<byte>?` | Decode standard-alphabet base64; `none` when the input is malformed. |
| `fn decodeUrl(text: string) -> List<byte>?` | Decode URL-safe base64; `none` when the input is malformed. |
| `fn isValid(text: string) -> bool` | `true` when `decode` accepts `text`. |
| `fn isValidUrl(text: string) -> bool` | `true` when `decodeUrl` accepts `text`. |
| `fn encodeString(text: string) -> string` | Base64 of the UTF-8 bytes of `text`. |
| `fn encodeStringUrl(text: string) -> string` | URL-safe base64 of the UTF-8 bytes of `text` (no padding). |
| `fn decodeString(text: string) -> string?` | Decode standard base64 and render the bytes as a UTF-8 string. |
| `fn decodeStringUrl(text: string) -> string?` | Decode URL-safe base64 and render the bytes as a UTF-8 string. |

Additional signatures:

| Function |
| --- |
| `fn encodeAlphabet(data: List<byte>, alphabet: string, pad: bool) -> string` |
| `fn decodeAlphabet(text: string, url: bool) -> List<byte>?` |
| `fn b64Value(cp: int, url: bool) -> int` |


<a id="std-encoding-base32"></a>
## `std.encoding.base32`

Base32 encoding and decoding, including the extended-hex alphabet.

```pkl
import * from std.encoding.base32
```

### Constants

| Name | Type |
| --- | --- |
| `STD_ALPHABET` | `string` |
| `HEX_ALPHABET` | `string` |

### Functions

| Function | Description |
| --- | --- |
| `fn encode(data: List<byte>) -> string` | Encode `data` with the standard alphabet and `=` padding. |
| `fn encodeNoPad(data: List<byte>) -> string` | Encode `data` with the standard alphabet and no padding. |
| `fn encodeHex(data: List<byte>) -> string` | Encode `data` with the extended-hex alphabet (`0`-`9`, `A`-`V`) and `=` padding. |
| `fn decode(text: string) -> List<byte>?` | Decode standard-alphabet base32 (either case, padded or unpadded); `none` when the input is malformed. |
| `fn decodeHex(text: string) -> List<byte>?` | Decode extended-hex base32 (either case, padded or unpadded); `none` when the input is malformed. |
| `fn b32Value(cp: int, hex: bool) -> int` | The value of the character at `i`, or `-1` when it is not in the alphabet. |
| `fn b32Digits(text: string, i: int, hex: bool) -> List<int>` | The values of the `count` characters starting at `i`, or an empty list when any character is invalid. |
| `fn isValid(text: string) -> bool` | `true` when `decode` accepts `text`. |
| `fn isValidHex(text: string) -> bool` | `true` when `decodeHex` accepts `text`. |
| `fn encodeString(text: string) -> string` | Base32 of the UTF-8 bytes of `text`. |
| `fn encodeStringHex(text: string) -> string` | Extended-hex base32 of the UTF-8 bytes of `text`. |
| `fn decodeString(text: string) -> string?` | Decode standard base32 and render the bytes as a UTF-8 string. |
| `fn decodeStringHex(text: string) -> string?` | Decode extended-hex base32 and render the bytes as a UTF-8 string. |

Additional signatures:

| Function |
| --- |
| `fn encodeAlphabet(data: List<byte>, alphabet: string, pad: bool) -> string` |
| `fn appendPads(sb: StringBuilder, count: int)` |
| `fn decodeAlphabet(text: string, hex: bool) -> List<byte>?` |


<a id="std-encoding-base58"></a>
## `std.encoding.base58`

Base58 encoding and decoding with the Bitcoin alphabet.

```pkl
import * from std.encoding.base58
```

### Constants

| Name | Type |
| --- | --- |
| `ALPHABET` | `string` |

### Functions

| Function | Description |
| --- | --- |
| `fn encode(data: List<byte>) -> string` | Encode `data` with the standard alphabet. |
| `fn decode(text: string) -> List<byte>?` | Decode standard-alphabet base58; `none` when a character is outside the alphabet. |
| `fn valueOf(cp: int, alphabet: string) -> int` | The index of character `cp` in `alphabet`, or `-1`. |
| `fn isValid(text: string) -> bool` | `true` when `decode` accepts `text`. |
| `fn encodeString(text: string) -> string` | Base58 of the UTF-8 bytes of `text`. |
| `fn decodeString(text: string) -> string?` | Decode base58 and render the bytes as a UTF-8 string. |

Additional signatures:

| Function |
| --- |
| `fn encodeAlphabet(data: List<byte>, alphabet: string) -> string` |
| `fn decodeAlphabet(text: string, alphabet: string) -> List<byte>?` |


<a id="std-encoding-base85"></a>
## `std.encoding.base85`

ASCII85 encoding and decoding.

```pkl
import * from std.encoding.base85
```

### Functions

| Function | Description |
| --- | --- |
| `fn pow85(n: int) -> int` | 85 to the power `n`. |
| `fn appendDigit(sb: StringBuilder, v: int, place: int)` | The `place`-th base-85 digit of `v` as an alphabet byte, appended to `sb`. |
| `fn encode(data: List<byte>) -> string` | The ASCII85 text for `data`. |
| `fn decode(text: string) -> List<byte>?` | The bytes named by ASCII85 `text`, or `none` when the text is malformed. |
| `fn encodeString(text: string) -> string` | The ASCII85 text for the UTF-8 bytes of `text`. |
| `fn decodeString(text: string) -> string?` | The UTF-8 string for ASCII85 `text`, or `none` when it is malformed. |
| `fn isValid(text: string) -> bool` | Whether `text` is well-formed ASCII85. |


<a id="std-encoding-hex"></a>
## `std.encoding.hex`

Hexadecimal encoding and decoding.

```pkl
import * from std.encoding.hex
```

### Constants

| Name | Type |
| --- | --- |
| `LOWER` | `string` |
| `UPPER` | `string` |

### Functions

| Function | Description |
| --- | --- |
| `fn encode(data: List<byte>) -> string` | Lowercase hex for `data`. |
| `fn encodeUpper(data: List<byte>) -> string` | Uppercase hex for `data`. |
| `fn decode(text: string) -> List<byte>?` | Decode hex; `none` for odd length or a non-hex character. |
| `fn isValid(text: string) -> bool` | `true` when `decode` accepts `text`. |
| `fn encodeString(text: string) -> string` | Hex of the UTF-8 bytes of `text`. |
| `fn decodeString(text: string) -> string?` | Decode hex and render the bytes as a UTF-8 string. |

Additional signatures:

| Function |
| --- |
| `fn encodeAlphabet(data: List<byte>, alphabet: string) -> string` |
| `fn hexValue(cp: int) -> int` |


<a id="std-encoding-url"></a>
## `std.encoding.url`

Percent-encoding and form encoding for URLs.

```pkl
import * from std.encoding.url
```

### Example

```pkl
import { encode, parseQuery } from std.encoding.url

fn main() {
    println(encode("a b/c"))
    let q = parseQuery("name=ada+lovelace&tag=pkl").unwrap()
    println(str(len(q)) + " " + q[0].name + "=" + q[0].value)
}
```

Output:

```text
a%20b%2Fc
2 name=ada lovelace
```

### Constants

| Name | Type |
| --- | --- |
| `HEX_DIGITS` | `string` |

### `class UrlParam`

One query parameter: a decoded name and value, in order.

| Member |
| --- |
| `constructor(name: string, value: string)` |
| `var name: string` |
| `var value: string` |

### Functions

| Function | Description |
| --- | --- |
| `fn encode(text: string) -> string` | Percent-encode `text`, leaving only the unreserved characters. |
| `fn encodePath(text: string) -> string` | Percent-encode `text`, leaving the unreserved characters and `/`. |
| `fn encodeForm(text: string) -> string` | Form-encode `text` (space as `+`, literal `+` as `%2B`). |
| `fn decode(text: string) -> string?` | Decode percent escapes; `none` for a malformed escape. |
| `fn decodeForm(text: string) -> string?` | Decode percent escapes and form `+`; `none` for a malformed escape. |
| `fn isValid(text: string) -> bool` | `true` when `decode` accepts `text`. |
| `fn parseQuery(text: string) -> List<UrlParam>?` | Split a form-encoded query string into ordered params; `none` for a malformed escape. |
| `fn buildQuery(params: List<UrlParam>) -> string` | Join `params` into a form-encoded query string. |

Additional signatures:

| Function |
| --- |
| `fn encodeWith(text: string, keepSlash: bool, form: bool) -> string` |
| `fn decodeWith(text: string, form: bool) -> string?` |
| `fn bytesToString(bs: List<byte>, lo: int, hi: int) -> string` |
| `fn isUnreserved(c: int) -> bool` |
| `fn hexValue(cp: int) -> int` |


<a id="std-encoding-csv"></a>
## `std.encoding.csv`

RFC 4180 CSV parsing and writing.

```pkl
import * from std.encoding.csv
```

### Example

```pkl
import { parse, stringify } from std.encoding.csv

fn main() {
    let rows = parse("name,count\nada,3\n").unwrap()
    println(str(len(rows)) + " " + rows[1][0])
    print(stringify(rows))
}
```

Output:

```text
2 ada
name,count
ada,3
```

### `class Parser`

| Member | Description |
| --- | --- |
| `fn eof() -> bool` | Whether the cursor is past the last byte. |
| `fn peek() -> int` | The byte at the cursor as `int`, or -1 at end of input. |
| `fn take() -> int` | Consume and return the byte at the cursor as `int`, or -1. |
| `fn takeLineEnd() -> bool` | Consume one LF or CRLF, returning false for a lone CR or anything else. |
| `fn readField() -> string?` | Read one field; `none` on a syntax error. |
| `fn readRecord() -> List<string>?` | Read one record (its terminator included); `none` on a syntax error. |

Additional signatures:

| Member |
| --- |
| `constructor(text: string)` |
| `var bs: List<byte>` |
| `var i: int` |

### Functions

| Function | Description |
| --- | --- |
| `fn parse(text: string) -> List<List<string>>?` | Parse a CSV document into records; `none` when it is malformed. |
| `fn stringify(rows: List<List<string>>) -> string` | The CSV text of `rows`, one LF-terminated record per row. |
| `fn stringifyCrlf(rows: List<List<string>>) -> string` | The CSV text of `rows`, one CRLF-terminated record per row. |

Additional signatures:

| Function |
| --- |
| `fn writeRows(rows: List<List<string>>, eol: string) -> string` |
| `fn writeField(out: StringBuilder, f: string, lone: bool)` |
| `fn needsQuotes(f: string, lone: bool) -> bool` |


<a id="std-encoding-toml"></a>
## `std.encoding.toml`

A dependency-free TOML subset parser.

```pkl
import * from std.encoding.toml
```

### Example

```pkl
import { Toml, parse, field, asStr, asInt } from std.encoding.toml

fn main() {
    let doc = parse("name = \"pickle\"\ncount = 3\n").unwrap()
    println(asStr(field(doc, "name").unwrapOr(Toml.TStr(""))).unwrapOr("?"))
    println(str(asInt(field(doc, "count").unwrapOr(Toml.TInt(0))).unwrapOr(0)))
}
```

Output:

```text
pickle
3
```

### `enum Toml`

| Variant |
| --- |
| `TStr(s: string)` |
| `TInt(n: int)` |
| `TBool(b: bool)` |
| `TArr(items: List<Toml>)` |
| `TTable(fields: Map<string, Toml>)` |

### `class Parser`

A recursive-descent parser cursor over the document bytes.

| Member | Description |
| --- | --- |
| `fn peek() -> int` | Byte at the cursor as `int`, or -1 at end of input. |
| `fn next() -> int` | Consume and return the byte at the cursor as `int`, or -1. |
| `fn skipInline()` | Skip spaces and tabs (not newlines). |
| `fn skipWs()` | Skip whitespace, newlines, and comments. |
| `fn lineEnd()` | Require the rest of the line to be blank or a comment. |
| `fn parseKeyPath() -> List<string>` | A dotted key path; an empty list after `fail` is set on error. Segments may be bare or quoted (`"vendor/package"`), as TOML allows. |
| `fn parseBasicString() -> Toml` | A `"..."` string with the small TOML escape set; sets `fail` on error. |
| `fn parseLiteralString() -> Toml` | A `'...'` literal string; sets `fail` on error. |
| `fn parseInt() -> Toml` | An integer with an optional sign; sets `fail` on error. |
| `fn eatWord(w: string) -> bool` | Whether the literal `w` starts at the cursor, consuming it on a match. |
| `fn parseArray() -> Toml` | An array value (may span lines); sets `fail` on error. |
| `fn parseValue() -> Toml` | Any value; sets `fail` on error. |
| `fn parseDoc() -> Toml?` | The document root table, or `none` on any syntax error. |
| `fn ensureTable(fields: Map<string, Toml>, key: string) -> Map<string, Toml>` | The table stored at `key`, creating it when absent. A non-table value sets `fail` and returns a scratch table. |

Additional signatures:

| Member |
| --- |
| `constructor(text: string)` |
| `var bs: List<byte>` |
| `var i: int` |
| `var fail: bool` |

### Functions

| Function | Description |
| --- | --- |
| `fn isAlpha(b: int) -> bool` | Whether `b` is an ASCII letter. |
| `fn isDigit(b: int) -> bool` | Whether `b` is an ASCII digit. |
| `fn isKeyByte(b: int) -> bool` | Whether `b` may appear in a bare key. |
| `fn emptyTable() -> Map<string, Toml>` | An empty table value. |
| `fn emptyArray() -> List<Toml>` | A typed empty array of values. |
| `fn parse(text: string) -> Toml?` | Parse a TOML document into its root table; `none` on any syntax error. |
| `fn typeOf(v: Toml) -> string` | The value's TOML type name (`string`, `int`, `bool`, `array`, `table`). |
| `fn asStr(v: Toml) -> string?` | The value as `string?`. |
| `fn asInt(v: Toml) -> int?` | The value as `int?`. |
| `fn asBool(v: Toml) -> bool?` | The value as `bool?`. |
| `fn field(v: Toml, key: string) -> Toml?` | Look up `key` in a table value; `none` when absent or not a table. |
| `fn at(v: Toml, i: int) -> Toml?` | The element at index `i` of an array value; `none` when out of range or not an array. |
| `fn size(v: Toml) -> int` | The number of elements in an array or keys in a table; 0 for scalars. |
| `fn keysOf(v: Toml) -> List<string>` | The keys of a table value; empty for non-tables. Order is the native `Map`'s, not document order. |


<a id="std-encoding-yaml"></a>
## `std.encoding.yaml`

A dependency-free YAML subset parser.

```pkl
import * from std.encoding.yaml
```

### Example

```pkl
import { Yaml, parse, field, asStr, asInt } from std.encoding.yaml

fn main() {
    let doc = parse("name: pickle\ncount: 3\n").unwrap()
    println(asStr(field(doc, "name").unwrapOr(Yaml.YStr(""))).unwrapOr("?"))
    println(str(asInt(field(doc, "count").unwrapOr(Yaml.YInt(0))).unwrapOr(0)))
}
```

Output:

```text
pickle
3
```

### `enum Yaml`

| Variant |
| --- |
| `YNull` |
| `YBool(b: bool)` |
| `YInt(n: int)` |
| `YFloat(x: float)` |
| `YStr(s: string)` |
| `YSeq(items: List<Yaml>)` |
| `YMap(keys: List<string>, vals: List<Yaml>)` |

### `class Row`

One significant source line: its indentation (in spaces) and trimmed text.

| Member |
| --- |
| `constructor(indent: int, text: string)` |
| `var indent: int` |
| `var text: string` |

### `class KeySplit`

One `key: value` split at the first top-level `:` that is followed by a space, tab, or end of line. `isMap` is false when there is no such colon (the text is then a scalar or sequence item).

| Member |
| --- |
| `constructor(isMap: bool, ok: bool, key: string, value: string)` |
| `var isMap: bool` |
| `var ok: bool` |
| `var key: string` |
| `var value: string` |

### `class Flow`

A single-line YAML scanner over one value or flow collection.

| Member | Description |
| --- | --- |
| `fn peek() -> int` | The byte at the cursor as `int`, or -1 at end. |
| `fn skipWs()` | Skip ASCII spaces and tabs. |
| `fn parseLine() -> Yaml` | Parse a complete inline value, allowing a trailing comment. |
| `fn parseValue(stopCommas: bool) -> Yaml` | One value. `stopCommas` is true inside flow collections, where `,`, `]`, and `}` terminate a plain scalar. |
| `fn parsePlain(stopCommas: bool) -> string` | A plain scalar token, trimmed. In block mode commas and braces are ordinary characters; in flow mode they end the token. |
| `fn parseDouble() -> string` | A `"..."` scalar with YAML escapes; sets `fail` on malformed input. |
| `fn readHex(n: int) -> int` | Read exactly `n` hex digits as an integer; sets `fail` on a bad digit. |
| `fn parseSingle() -> string` | A `'...'` scalar, where `''` is a literal quote. |
| `fn parseFlowSeq() -> Yaml` | A `[...]` flow sequence. |
| `fn parseFlowKey() -> string` | A flow-mapping key: quoted or plain up to `:`. |
| `fn parseFlowMap() -> Yaml` | A `{...}` flow mapping. |

Additional signatures:

| Member |
| --- |
| `constructor(text: string)` |
| `var bs: List<byte>` |
| `var i: int` |
| `var fail: bool` |

### `class Parser`

The indentation-aware document parser.

| Member | Description |
| --- | --- |
| `fn scanRows(text: string)` | Split `text` into significant rows, dropping blank and comment lines. |
| `fn scanLine(text: string, start: int, end: int)` | Scan one line `[start, end)` of `text`. |
| `fn parseDoc() -> Yaml?` | Parse the whole document. |
| `fn parseNode(indent: int) -> Yaml` | Parse the block starting at the cursor at `indent`. |
| `fn parseSeq(indent: int) -> Yaml` | A block sequence at `indent`. |
| `fn parseSeqMap(first: string, entryIndent: int) -> Yaml` | A mapping that begins on the same line as a sequence dash. Continuation keys sit at `entryIndent`; deeper lines belong to the previous value. |
| `fn parseMap(indent: int) -> Yaml` | A block mapping at `indent`. |

Additional signatures:

| Member |
| --- |
| `constructor(text: string)` |
| `var rows: List<Row>` |
| `var pos: int` |
| `var fail: bool` |
| `var depth: int` |

### Functions

| Function | Description |
| --- | --- |
| `fn emptyYaml() -> List<Yaml>` | A typed empty value list. |
| `fn emptyStrings() -> List<string>` | A typed empty string list. |
| `fn emptyRows() -> List<Row>` | A typed empty row list. |
| `fn isPad(b: int) -> bool` | Whether `b` is an ASCII space or tab. |
| `fn isDigit(b: int) -> bool` | Whether `b` is an ASCII digit. |
| `fn digitValue(b: int, base: int) -> int` | The value of `b` as a digit in `base`, or -1 when it is not one. |
| `fn hexVal(b: int) -> int` | The value of a hex digit, or -1. |
| `fn sliceBytes(s: string, lo: int, hi: int) -> string` | The byte slice `[lo, hi)` of `s`, clamped and safe for any offsets. |
| `fn trimPads(s: string) -> string` | Trim ASCII spaces and tabs from both ends of `s`. |
| `fn trimLeftPads(s: string) -> string` | Trim ASCII spaces and tabs from the start of `s`. |
| `fn pushUtf8(out: List<byte>, cp: int)` | Append the UTF-8 encoding of scalar `cp` to `out`. |
| `fn isScalar(cp: int) -> bool` | Whether `cp` is a Unicode scalar value (no surrogates, in range). |
| `fn markerKind(text: string) -> int` | Whether `text` is a document marker: `---` or `...` optionally followed by a comment. Returns 1 for `---`, 2 for `...`, and 0 otherwise. |
| `fn isDashRow(text: string) -> bool` | Whether `text` starts a block sequence entry (`-` alone or `- `). |
| `fn startsFlow(text: string) -> bool` | Whether `text` starts a single-line flow collection (`[` or `{`). |
| `fn findColon(text: string) -> int` | The offset of the first top-level `:` that is followed by a space, tab, or end of input; -1 when there is none. Quoted sections are skipped. |
| `fn okPlainStart(c: int) -> bool` | Whether plain text may start with byte `c` (a reserved indicator when it is `&`, `*`, `!`, `\|`, `>`, `@`, `` ` ``, `%`, or a structural bracket). |
| `fn resolvePlain(tok: string) -> Yaml` | Resolve a trimmed plain token to a typed scalar. |
| `fn parseNumberToken(t: string) -> Yaml?` | Parse a YAML number token; `none` when it is not one. |
| `fn hasKey(keys: List<string>, key: string) -> bool` | Whether `keys` already contains `key`. |
| `fn keyIndex(keys: List<string>, key: string) -> int` | The index of `key` in `keys`, or -1. |
| `fn parseQuotedKey(s: string) -> string?` | A quoted key parsed as a complete token; `none` when malformed. |
| `fn splitKey(text: string) -> KeySplit` | Split a line at its top-level `key:`. `isMap` is false when the line has no spaced colon; `ok` is false when the key part is malformed. |
| `fn parse(text: string) -> Yaml?` | Parse a YAML document; `none` on any syntax error or unsupported construct. |
| `fn typeOf(v: Yaml) -> string` | The value's type name: `null`, `bool`, `int`, `float`, `string`, `sequence`, or `mapping`. |
| `fn asStr(v: Yaml) -> string?` | The value as `string?`. |
| `fn asInt(v: Yaml) -> int?` | The value as `int?`. |
| `fn asFloat(v: Yaml) -> float?` | The value as `float?`; an int is widened. |
| `fn asBool(v: Yaml) -> bool?` | The value as `bool?`. |
| `fn isNull(v: Yaml) -> bool` | Whether the value is null. |
| `fn field(v: Yaml, key: string) -> Yaml?` | Look up `key` in a mapping value; `none` when absent or not a mapping. |
| `fn has(v: Yaml, key: string) -> bool` | Whether a mapping value has `key`. |
| `fn at(v: Yaml, i: int) -> Yaml?` | The element at index `i` of a sequence value; `none` when out of range or not a sequence. |
| `fn size(v: Yaml) -> int` | The number of elements in a sequence or keys in a mapping; 0 for scalars. |
| `fn keysOf(v: Yaml) -> List<string>` | The keys of a mapping in document order; empty for non-mappings. |
| `fn keyAt(v: Yaml, i: int) -> string?` | The key at position `i` of a mapping in document order; `none` when out of range or not a mapping. |
| `fn valueAt(v: Yaml, i: int) -> Yaml?` | The value at position `i` of a mapping in document order; `none` when out of range or not a mapping. |


<a id="std-encoding-xml"></a>
## `std.encoding.xml`

XML escaping, entity decoding, name checks, and element markup.

```pkl
import * from std.encoding.xml
```

### `class Attribute`

An attribute name/value pair.

| Member |
| --- |
| `constructor(name: string, value: string)` |
| `var name: string` |
| `var value: string` |

### Functions

| Function | Description |
| --- | --- |
| `fn emptyAttributes() -> List<Attribute>` | A typed empty attribute list. |
| `fn escapeText(text: string) -> string` | Escape `&`, `<`, and `>` in text content. |
| `fn escapeAttr(text: string) -> string` | Escape `&`, `<`, `>`, `"`, and `'` in an attribute value. |
| `fn sliceOf(bs: List<byte>, lo: int, hi: int) -> string` | The bytes `bs[lo..hi)` as a string. |
| `fn hexDigitValue(cp: int) -> int` | The numeric value of one hexadecimal digit, or `-1`. |
| `fn isScalar(cp: int) -> bool` | Whether `cp` is a Unicode scalar value that can be encoded as UTF-8. |
| `fn numericReference(body: string) -> string?` | The replacement for a numeric character reference body (no `#`), or `none`. |
| `fn entityValue(body: string) -> string?` | The replacement for an entity body (the text between `&` and `;`), or `none` for an unknown or malformed reference. |
| `fn unescape(text: string) -> string` | Decode the entities and character references in `text`; unknown or malformed references are kept literally. |
| `fn isNameStart(b: int) -> bool` | Whether byte `b` can start an XML name. |
| `fn isNameChar(b: int) -> bool` | Whether byte `b` can continue an XML name. |
| `fn isValidName(name: string) -> bool` | Whether `name` is a non-empty XML name by the ASCII rule above. |
| `fn isSpace(b: int) -> bool` | Whether byte `b` is XML whitespace (space, tab, CR, LF). |
| `fn parseAttributes(body: string) -> List<Attribute>?` | Parse the attribute part of a start tag into name/value pairs (values entity-decoded); `none` when the text is malformed. |
| `fn hasAttribute(attrs: List<Attribute>, name: string) -> bool` | Whether `attrs` already contains `name`. |
| `fn renderAttribute(a: Attribute) -> string` | `name="value"` with the value escaped. |
| `fn renderAttributes(attrs: List<Attribute>) -> string` | The attributes rendered with single spaces and a leading space (empty for an empty list). |
| `fn element(name: string, attrs: List<Attribute>, inner: string) -> string` | `<name attrs>inner</name>`; the caller supplies valid names. |
| `fn selfClosingElement(name: string, attrs: List<Attribute>) -> string` | `<name attrs/>`; the caller supplies valid names. |

