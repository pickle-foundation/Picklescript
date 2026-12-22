# HTTP

An HTTP/1.1 client and server over the `std.net.Conn` byte stream.

Modules on this page:

- [`std.net.http`](#std-net-http)

<a id="std-net-http"></a>
## `std.net.http`

An HTTP/1.1 client and server over the `std.net.Conn` byte stream.

```pkl
import * from std.net.http
```

### Example

```pkl
import * from std.net.http
import * from std.net
import * from std.thread

fn handler(req: HttpRequest) -> HttpResponse {
    let res = HttpResponse(200)
    res.setBodyText("hello " + req.target)
    res
}

fn main() {
    let server = HttpServer.bind("127.0.0.1", 0, handler).unwrap()
    let port = server.localPort()
    let client = spawn(fn () {
        let c = HttpClient.connect("127.0.0.1", port).unwrap()
        let res = c.get("/world").unwrap()
        println(str(res.status) + " " + res.bodyText())
        c.close()
    })
    server.serveOnce()
    client.join()
    server.close()
}
```

Output:

```text
200 hello /world
```

### Constants

| Name | Type | Description |
| --- | --- | --- |
| `HTTP_MAX_HEAD` | `int` | Default cap on one message's start line plus header block, in bytes. |
| `HTTP_MAX_BODY` | `int` | Default cap on one decoded body, in bytes. |
| `HTTP_MAX_LINE` | `int` | Longest single header line, including its CRLF. |
| `HTTP_MAX_CHUNK_LINE` | `int` | Longest chunk-size line (size plus extensions). |
| `DETACHED_IDLE_MS` | `int` | Idle bound a detached worker uses when the server left `idleTimeoutMs` at 0 (30000 ms). |

Additional signatures:

| Name | Type |
| --- | --- |
| `BODY_NONE` | `int` |
| `BODY_LENGTH` | `int` |
| `BODY_CHUNKED` | `int` |
| `BODY_UNTIL_CLOSE` | `int` |
| `BODY_INVALID` | `int` |
| `TE_NONE` | `int` |
| `TE_CHUNKED` | `int` |
| `TE_OTHER` | `int` |
| `CL_MISSING` | `int` |
| `CL_INVALID` | `int` |

### `class HttpHeaders`

Ordered, case-insensitive multimap of header fields. Lookup preserves the original spelling; comparisons fold ASCII `A-Z` only.

| Member | Description |
| --- | --- |
| `fn set(name: string, value: string)` | Replace the first matching field, or append a new one. |
| `fn add(name: string, value: string)` | Append a field, keeping an existing one with the same name. |
| `fn isValid() -> bool` | True when every name is a token and every value is visible ASCII/tab. |

Additional signatures:

| Member |
| --- |
| `constructor()` |
| `var names: List<string>` |
| `var values: List<string>` |
| `fn clear()` |
| `fn lenHeaders() -> int` |
| `fn nameAt(i: int) -> string` |
| `fn valueAt(i: int) -> string` |
| `fn get(name: string) -> string?` |
| `fn getOr(name: string, fallback: string) -> string` |
| `fn getAll(name: string) -> List<string>` |
| `fn countOf(name: string) -> int` |
| `fn has(name: string) -> bool` |
| `fn remove(name: string)` |

### `class HttpRequest`

| Member | Description |
| --- | --- |
| `var closeAfter: bool` | Computed on read: the connection must not carry another request. |
| `fn bodyText() -> string` | Decode the body as UTF-8 text. Lossy for non-text bodies; use `body` when the bytes matter. |

Additional signatures:

| Member |
| --- |
| `constructor(method: string, target: string)` |
| `var method: string` |
| `var target: string` |
| `var version: string` |
| `var headers: HttpHeaders` |
| `var body: List<byte>` |
| `var trailers: HttpHeaders` |
| `fn setHeader(name: string, value: string)` |
| `fn addHeader(name: string, value: string)` |
| `fn header(name: string) -> string?` |
| `fn setBodyBytes(data: List<byte>)` |
| `fn setBodyText(text: string)` |

### `class HttpResponse`

| Member | Description |
| --- | --- |
| `var closeAfter: bool` | The connection must not carry another response. A handler may set this to end keep-alive; the server closes after sending it. |

Additional signatures:

| Member |
| --- |
| `constructor(status: int, reason: string = "")` |
| `var version: string` |
| `var status: int` |
| `var reason: string` |
| `var headers: HttpHeaders` |
| `var body: List<byte>` |
| `var trailers: HttpHeaders` |
| `fn setHeader(name: string, value: string)` |
| `fn addHeader(name: string, value: string)` |
| `fn header(name: string) -> string?` |
| `fn bodyText() -> string` |
| `fn setBodyBytes(data: List<byte>)` |
| `fn setBodyText(text: string)` |
| `fn ok() -> bool` |

### `class HttpStartLine`

| Member |
| --- |
| `constructor(first: string, second: string, third: string)` |
| `var first: string` |
| `var second: string` |
| `var third: string` |

### `class HttpReader`

A buffering layer over one `Conn`. The buffer is what makes keep-alive correct: bytes read past one message's body stay here for the next one.

| Member | Description |
| --- | --- |
| `fn compact()` | Drop the consumed prefix. Called only after a complete unit (line or exact block) has been copied out. |
| `fn fill() -> int` | 1: data appended; 0: clean EOF; -1: error (recorded in `error`). |
| `fn readLine(max: int) -> List<byte>?` | One line without its CRLF/LF. `none` on EOF or error. A partial line at EOF is a protocol error; EOF before any byte is a clean close. |
| `fn readExact(n: int) -> List<byte>?` | Exactly `n` bytes; a short stream is a protocol error. |
| `fn readToEof(limit: int) -> List<byte>?` | Every remaining byte up to EOF, bounded by `limit`. |
| `fn readTrailers() -> HttpHeaders?` | Consume trailer fields after a zero chunk. Returns the trailers, or `none` on error. A zero-size return value means an empty set. |

Additional signatures:

| Member |
| --- |
| `constructor(conn: Conn, maxHeadBytes: int = HTTP_MAX_HEAD, maxBodyBytes: int = HTTP_MAX_BODY)` |
| `var conn: Conn` |
| `var buf: List<byte>` |
| `var pos: int` |
| `var eof: bool` |
| `var failed: bool` |
| `var error: NetError` |
| `var maxHeadBytes: int` |
| `var maxBodyBytes: int` |
| `var lastTrailers: HttpHeaders` |
| `fn available() -> int` |
| `fn fail(kind: int, message: string)` |
| `fn failProtocol(message: string)` |
| `fn failTooLarge(message: string)` |
| `fn reset()` |
| `fn readChunked(limit: int) -> List<byte>?` |

### `class HttpConn`

One HTTP/1.1 connection over a `Conn`. Owns the `Conn` unless `ownsConn` is false. Messages carry their own keep-alive decision (`closeAfter`).

| Member | Description |
| --- | --- |
| `fn readRequest() -> HttpRequest?` | Read one request. `none` means a clean close or a parse/framing error; `lastError()` tells them apart. |
| `fn readResponse(method: string = "") -> HttpResponse?` | Read one response. Pass the request method so HEAD framing (and the 1xx/204/304 rules) stay aligned with the peer. Interim 1xx responses are consumed until the final one; 101 is returned to the caller. |
| `fn close()` | Idempotent close. Only closes the underlying `Conn` when this object owns it. |

Additional signatures:

| Member |
| --- |
| `constructor(conn: Conn, maxHeadBytes: int = HTTP_MAX_HEAD, maxBodyBytes: int = HTTP_MAX_BODY, ownsConn: bool = true)` |
| `var conn: Conn` |
| `var reader: HttpReader` |
| `var closed: bool` |
| `var ownsConn: bool` |
| `fn lastError() -> NetError` |
| `fn reset()` |
| `fn setRecvTimeoutMs(ms: int) -> bool` |
| `fn readHeaderBlock(first: List<byte>, headers: HttpHeaders) -> bool` |
| `fn readRequestBody(req: HttpRequest) -> bool` |
| `fn readResponseBody(res: HttpResponse, method: string) -> bool` |
| `fn writeAll(data: List<byte>) -> bool` |
| `fn writeRequest(req: HttpRequest) -> bool` |
| `fn writeResponse(res: HttpResponse, method: string = "") -> bool` |

### `class HttpClient`

A persistent HTTP client over one `Conn`. It does not auto-reconnect: once a response is close-delimited or says `Connection: close`, `send` refuses to reuse the connection and the caller closes it (or opens a new one).

| Member | Description |
| --- | --- |
| `static fn connect(host: string, port: int, timeoutMs: int = 0, err: NetError? = none) -> HttpClient?` | Plain TCP connect. For TLS, connect/wrap yourself and use `over`. |
| `static fn over(conn: Conn, host: string, port: int = 80) -> HttpClient` | Take over an already-connected transport (usually a `TlsStream`). |
| `fn send(req: HttpRequest) -> HttpResponse?` | Send one request and read its response. `none` on transport/framing error (see `lastError`) or when the connection is no longer reusable. |

Additional signatures:

| Member |
| --- |
| `constructor(conn: Conn, host: string, port: int = 80)` |
| `var conn: Conn` |
| `var http: HttpConn` |
| `var host: string` |
| `var port: int` |
| `var keepAlive: bool` |
| `var reusable: bool` |
| `var closed: bool` |
| `fn lastError() -> NetError` |
| `fn setRecvTimeoutMs(ms: int) -> bool` |
| `fn close()` |
| `fn exchange(method: string, target: string, body: List<byte>) -> HttpResponse?` |
| `fn get(target: string) -> HttpResponse?` |
| `fn head(target: string) -> HttpResponse?` |
| `fn post(target: string, body: List<byte>) -> HttpResponse?` |
| `fn postText(target: string, text: string) -> HttpResponse?` |

### `class HttpServer`

An HTTP server over one listener. `serveOnce` accepts one connection and serves that connection's requests until the peer closes, a response says close, or no next request arrives within `idleTimeoutMs`; it runs on the caller's thread. `serveOnceDetached` runs the same path on a new task, so several workers can serve one listener concurrently. The handler runs on whichever thread serves the connection.

`idleTimeoutMs` bounds the wait for the next request on a kept-alive connection. 0 disables the bound for `serveOnce`, `serveConn` and `serveOnceTimeout`. A detached worker otherwise falls back to `DETACHED_IDLE_MS`, so a quiet peer cannot pin its task forever. An idle timeout is a clean close: `lastError()` stays clear for it.

| Member | Description |
| --- | --- |
| `fn serveConn(conn: Conn) -> int` | Serve requests on one already-accepted transport (plain or TLS) until the peer closes, a response says close, or `idleTimeoutMs` expires. Returns the number of requests handled and closes the connection. |
| `fn setIdleTimeout(ms: int) -> HttpServer` | Set the idle bound and return the server; negative means no bound. |
| `fn serveOnce() -> bool` | Accept one connection and serve it. False when accept failed or no request was handled. |
| `fn serveOnceTimeout(ms: int) -> bool` | `serveOnce` with a bound on `accept` only. Use `idleTimeoutMs` to bound the connection once accepted. |
| `fn serveOnceDetached(ms: int) -> Task?` | Accept and serve one connection on a new task. `none` when the server is already closed; the caller joins the task to wait for the connection to finish. Several detached workers may share one listener. The worker closes a quiet kept-alive connection after `idleTimeoutMs`, or `DETACHED_IDLE_MS` when the server left it at 0. |

Additional signatures:

| Member |
| --- |
| `constructor(listener: TcpListener, handler: fn (HttpRequest) -> HttpResponse)` |
| `var listener: TcpListener` |
| `var handler: fn (HttpRequest) -> HttpResponse` |
| `var error: NetError` |
| `var closed: bool` |
| `var idleTimeoutMs: int` |
| `static fn bind(host: string, port: int, handler: fn (HttpRequest) -> HttpResponse, err: NetError? = none) -> HttpServer?` |
| `fn localPort() -> int` |
| `fn lastError() -> NetError` |
| `fn close()` |

### Functions

| Function | Description |
| --- | --- |
| `fn isTokenChar(c: int) -> bool` | RFC 7230 tchar, the bytes allowed in a field name or method token. |
| `fn isValueChar(c: int) -> bool` | A visible ASCII text byte or horizontal tab (accepted in field values). |
| `fn commaTokens(value: string) -> List<string>` | Split a comma-list header value into trimmed, lowercased tokens. |
| `fn isFieldText(s: string) -> bool` | Visible ASCII or tab; no CR, LF, NUL, or other controls. |
| `fn headerHasToken(h: HttpHeaders, name: string, token: string) -> bool` | True when any `name` field contains `token` in its comma-list. |
| `fn transferCoding(h: HttpHeaders) -> int` | Transfer coding of the final `Transfer-Encoding` token, per RFC 7230. |
| `fn parseDecimal(s: string) -> int` | Parse one non-negative decimal, rejecting signs, blanks, and overflow. |
| `fn chunkSizeText(n: int) -> string` | Lowercase hexadecimal for a chunk-size line. RFC 7230 chunk sizes are hex, not decimal; a decimal length such as 18 is otherwise read as 0x18. |
| `fn contentLength(h: HttpHeaders) -> int` | Decoded Content-Length: `CL_MISSING`, `CL_INVALID`, or the value. Every field and every comma-list element must agree. |
| `fn parseRequestLine(line: List<byte>) -> HttpStartLine?` | `METHOD SP request-target SP HTTP-version`, exactly two spaces. |
| `fn parseStatusLine(line: List<byte>) -> HttpStartLine?` | `HTTP-version SP status [SP reason-phrase]`; the reason may contain spaces. |
| `fn appendHeaderLine(h: HttpHeaders, line: List<byte>) -> bool` | Parse and append one `name: value` line. Names are token bytes with no whitespace before the colon; values are trimmed OWS. |
| `fn prepareRequest(req: HttpRequest)` | Fill in the framing headers a sender must provide. Idempotent. |
| `fn serializeRequest(req: HttpRequest) -> List<byte>?` | Full request bytes, including a chunked encoding when the headers ask for one. Returns `none` when a header is not serializable. |
| `fn parseChunkSize(line: List<byte>) -> int` | Chunk size: hex digits before an optional `;extension`, OWS-trimmed. |
| `fn hostHeader(host: string, port: int) -> string` | `Host` header value. IPv6 literals are bracketed; port 80 and a non-positive port are omitted (pass 0 when the caller terminates TLS and wants the scheme's default port left implicit). |
| `fn request(host: string, port: int, method: string, target: string, body: List<byte>) -> HttpResponse?` | One-shot request: connect, send with `Connection: close`, read, close. |
| `fn serveOnce(listener: TcpListener, handler: fn (HttpRequest) -> HttpResponse) -> bool` | Compatibility helper: serve one accepted connection with `handler`. |

Additional signatures:

| Function |
| --- |
| `fn byteSlice(data: List<byte>, lo: int, hi: int) -> List<byte>` |
| `fn bytesEqual(a: List<byte>, b: List<byte>) -> bool` |
| `fn indexOfByte(data: List<byte>, needle: int, start: int) -> int` |
| `fn isOws(c: int) -> bool` |
| `fn asciiText(data: List<byte>, lo: int, hi: int) -> string?` |
| `fn fieldText(data: List<byte>, lo: int, hi: int) -> string?` |
| `fn asciiLowerByte(c: int) -> int` |
| `fn asciiLower(s: string) -> string` |
| `fn eqIgnoreCase(a: string, b: string) -> bool` |
| `fn isTokenText(s: string) -> bool` |
| `fn reasonForStatus(status: int) -> string` |
| `fn response(status: int) -> HttpResponse` |
| `fn statusHasNoBody(status: int) -> bool` |
| `fn requestWantsKeepAlive(req: HttpRequest) -> bool` |
| `fn responseWantsKeepAlive(res: HttpResponse) -> bool` |
| `fn isHttpVersion(s: string) -> bool` |
| `fn prepareResponse(res: HttpResponse)` |
| `fn headersBlock(h: HttpHeaders) -> string?` |
| `fn isRequestTarget(s: string) -> bool` |
| `fn serializeRequestHead(req: HttpRequest) -> string?` |
| `fn serializeResponseHead(res: HttpResponse) -> string?` |
| `fn appendChunkedBody(out: List<byte>, body: List<byte>)` |
| `fn serializeResponse(res: HttpResponse) -> List<byte>?` |
| `fn get(host: string, port: int, target: string) -> HttpResponse?` |
| `fn post(host: string, port: int, target: string, body: List<byte>) -> HttpResponse?` |
| `fn postText(host: string, port: int, target: string, text: string) -> HttpResponse?` |

