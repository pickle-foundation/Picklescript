# JSON

Parse, inspect, and write JSON documents.

Modules on this page:

- [`std.json`](#std-json)

<a id="std-json"></a>
## `std.json`

A JSON value tree with parsing and canonical stringification.

```pkl
import * from std.json
```

### Example

```pkl
import { Json, parse, stringify, asStr, field } from std.json

fn main() {
    let doc = Json.JObj({"name": Json.JStr("ada")})
    let text = stringify(doc)
    println(text)

    let back = parse(text).unwrap()
    println(asStr(field(back, "name").unwrapOr(Json.JNull)).unwrapOr("?"))
}
```

Output:

```text
{"name":"ada"}
ada
```

### `enum Json`

A JSON value tree (`std.json`): `null`, bool, number (as `float`), string, array, or object. `parse(text)` returns `none` on any syntax error; `stringify(v)` emits the canonical compact form. Numbers are held as `float` (`str(float)` renders `10.0` as `"10"`, `1.5` as `"1.5"`).

| Variant |
| --- |
| `JNull` |
| `JBool(b: bool)` |
| `JNum(n: float)` |
| `JStr(s: string)` |
| `JArr(items: List<Json>)` |
| `JObj(fields: Map<string, Json>)` |

### `class JsonReader`

A recursive-descent parser cursor over `text`'s bytes.

| Member | Description |
| --- | --- |
| `fn peek() -> int` | Byte at the cursor as `int`, or -1 at end of input. |
| `fn next() -> int` | Consume and return the byte at the cursor as `int`, or -1. |
| `fn skipWs()` | Skip whitespace (space, tab, CR, LF). |
| `fn parseValue() -> Json?` | Parse any JSON value; `none` on error. |
| `fn parseString() -> string?` | Parse a double-quoted string (handles `\uXXXX` escapes and surrogate pairs); `none` on error or unterminated input. |
| `fn parseObject() -> Json?` | Parse an object; `none` on error. Entry order follows the host map. |
| `fn parseArray() -> Json?` | Parse an array; `none` on error. |
| `fn parseNumber() -> Json?` | Parse a number into `float`; `none` on malformed digits. |

Additional signatures:

| Member |
| --- |
| `constructor(text: string)` |
| `var bs: List<byte>` |
| `var i: int` |

### Functions

| Function | Description |
| --- | --- |
| `fn parse(text: string) -> Json?` | Parse a JSON document (must consume the entire input); `none` on error. |
| `fn stringify(v: Json) -> string` | The canonical compact text of `v`. |
| `fn elemStringify(items: List<Json>) -> string` | Values joined by commas (no brackets). |
| `fn hex4(n: int) -> string` | Four lowercase hex digits for `n`. |
| `fn typeOf(v: Json) -> string` | The value's JSON type name (`null`, `bool`, `number`, `string`, `array`, `object`). |
| `fn asBool(v: Json) -> bool?` | The value as `bool?`. |
| `fn asNum(v: Json) -> float?` | The value as `float?`. |
| `fn asStr(v: Json) -> string?` | The value as `string?`. |
| `fn field(v: Json, key: string) -> Json?` | Look up `key` in an object value; `none` when it is not an object or the key is absent. |

