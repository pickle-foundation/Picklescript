# WebSocket

An RFC 6455 WebSocket client and server over the `std.net.Conn` byte stream.

Modules on this page:

- [`std.net.websocket`](#std-net-websocket)

<a id="std-net-websocket"></a>
## `std.net.websocket`

An RFC 6455 WebSocket client and server over the `std.net.Conn` byte stream.

```pkl
import * from std.net.websocket
```

### Constants

| Name | Type | Description |
| --- | --- | --- |
| `WS_GUID` | `string` | The fixed GUID appended to the client key for the accept hash. |

Additional signatures:

| Name | Type |
| --- | --- |
| `OP_CONT` | `int` |
| `OP_TEXT` | `int` |
| `OP_BINARY` | `int` |
| `OP_CLOSE` | `int` |
| `OP_PING` | `int` |
| `OP_PONG` | `int` |
| `WS_MAX_HEAD` | `int` |
| `WS_MAX_LINE` | `int` |
| `WS_MAX_CONTROL` | `int` |
| `WS_MAX_FRAME` | `int` |
| `WS_MAX_MESSAGE` | `int` |
| `CLOSE_NORMAL` | `int` |
| `CLOSE_GOING_AWAY` | `int` |
| `CLOSE_PROTOCOL` | `int` |
| `CLOSE_DATA` | `int` |
| `CLOSE_NO_STATUS` | `int` |
| `CLOSE_ABNORMAL` | `int` |
| `CLOSE_BAD_PAYLOAD` | `int` |
| `CLOSE_TOO_BIG` | `int` |

### `class WsReader`

Byte reader shared by the handshake and the frame layer. Keeping one buffer means bytes that arrived in the same TCP segment as the end of the handshake are not lost when the connection switches to WebSocket frames.

| Member | Description |
| --- | --- |
| `fn fill() -> int` | 1: data appended; 0: clean EOF; -1: error (recorded in `error`). |
| `fn readLine(max: int) -> List<byte>?` | One line without its CRLF/LF. `none` at EOF or on error. |
| `fn readExact(n: int) -> List<byte>?` | Exactly `n` bytes. A short stream is an abnormal close. |

Additional signatures:

| Member |
| --- |
| `constructor(conn: Conn)` |
| `var conn: Conn` |
| `var buf: List<byte>` |
| `var pos: int` |
| `var eof: bool` |
| `var failed: bool` |
| `var error: NetError` |
| `fn available() -> int` |
| `fn fail(kind: int, message: string)` |
| `fn compact()` |

### `class WsRequestHead`

| Member |
| --- |
| `constructor(method: string, target: string, version: string, headers: HttpHeaders)` |
| `var method: string` |
| `var target: string` |
| `var version: string` |
| `var headers: HttpHeaders` |

### `class WsResponseHead`

| Member |
| --- |
| `constructor(version: string, status: int, reason: string, headers: HttpHeaders)` |
| `var version: string` |
| `var status: int` |
| `var reason: string` |
| `var headers: HttpHeaders` |

### `class WsFrameHead`

| Member |
| --- |
| `constructor(fin: bool, opcode: int, masked: bool, length: int, maskKey: List<byte>)` |
| `var fin: bool` |
| `var opcode: int` |
| `var masked: bool` |
| `var length: int` |
| `var maskKey: List<byte>` |

### `class WsFrame`

| Member |
| --- |
| `constructor(fin: bool, opcode: int, masked: bool, payload: List<byte>)` |
| `var fin: bool` |
| `var opcode: int` |
| `var masked: bool` |
| `var payload: List<byte>` |

### `class WsMessage`

| Member |
| --- |
| `constructor(opcode: int, data: List<byte>)` |
| `var opcode: int` |
| `var data: List<byte>` |
| `fn isText() -> bool` |
| `fn isBinary() -> bool` |
| `fn text() -> string` |

### `class WsClose`

| Member |
| --- |
| `constructor(code: int, reason: string)` |
| `var code: int` |
| `var reason: string` |

### `class WsConn`

One upgraded WebSocket connection. Not safe for concurrent use by two threads: a reader and a writer may run at the same time only if the caller serializes frames and accepts that `readMessage` can auto-send a pong.

| Member | Description |
| --- | --- |
| `fn isClosing() -> bool` | `true` while the local side has sent a close frame, even if the peer's close has not arrived yet. |
| `fn takePong() -> List<byte>?` | The most recent pong payload, or `none` if no pong arrived since the previous call. |
| `static fn attach(conn: Conn, client: bool, protocol: string = "") -> WsConn` | Wrap a stream that both peers have already upgraded (for tests or a custom handshake). `client` selects the masking role. |
| `static fn handshakeClient(conn: Conn, host: string, port: int, path: string, key: string, protocol: string = "", err: NetError? = none) -> WsConn?` | Perform the client handshake over an existing `Conn`. `key` must be the base64 encoding of 16 random bytes; `over` generates one for callers that do not need deterministic bytes. |
| `static fn over(conn: Conn, host: string, port: int, path: string, protocol: string = "", err: NetError? = none) -> WsConn?` | Client handshake over an existing `Conn`, with a fresh random key. |
| `static fn connect(host: string, port: int, path: string, timeoutMs: int = 0, protocol: string = "", err: NetError? = none) -> WsConn?` | Connect over TCP, set the receive timeout used for the handshake, and upgrade. `timeoutMs` bounds each connect attempt and the handshake read; zero leaves the socket unbounded. |
| `static fn accept(conn: Conn, protocols: List<string>, err: NetError? = none) -> WsConn?` | Upgrade a server-side `Conn`. On a malformed or unacceptable handshake an HTTP error response is written when possible and `none` is returned with `err` set. |
| `fn sendFrame(opcode: int, payload: List<byte>, fin: bool) -> bool` | Send a data frame. `opcode` is TEXT, BINARY, or CONT; control frames have dedicated methods so their invariants cannot be bypassed. |
| `fn sendMessage(opcode: int, payload: List<byte>) -> bool` | Send one complete text or binary message. |
| `fn sendClose(code: int, reason: string) -> bool` | Start the close handshake. The connection remains open until the peer's close arrives (`readMessage` completes it) or `close` aborts it. A `code` of zero sends an empty close payload (no status). |
| `fn readMessage() -> WsMessage?` | The next complete data message, or `none` when the connection closes or fails. Pings are answered and pongs recorded while waiting. Inspect `isClosed`, `closeCode`, and `lastError` to distinguish a clean close from a transport failure. |

Additional signatures:

| Member |
| --- |
| `constructor(conn: Conn, reader: WsReader, client: bool, protocol: string, maxFrame: int, maxMessage: int)` |
| `var conn: Conn` |
| `var reader: WsReader` |
| `var client: bool` |
| `var protocol: string` |
| `var closed: bool` |
| `var closeSent: bool` |
| `var closeCode: int` |
| `var closeReason: string` |
| `var error: NetError` |
| `var maxFrame: int` |
| `var maxMessage: int` |
| `var lastPong: List<byte>` |
| `var pongSeen: bool` |
| `var fragmentOpcode: int` |
| `var fragments: List<byte>` |
| `fn lastError() -> NetError` |
| `fn isClosed() -> bool` |
| `fn copyTransportError(src: NetError)` |
| `fn sendRaw(opcode: int, payload: List<byte>, fin: bool) -> bool` |
| `fn sendText(text: string) -> bool` |
| `fn sendBinary(data: List<byte>) -> bool` |
| `fn sendPing(payload: List<byte>) -> bool` |
| `fn sendPong(payload: List<byte>) -> bool` |
| `fn close()` |
| `fn finishMessage(opcode: int, data: List<byte>) -> WsMessage?` |
| `fn failWith(code: int, kind: int, message: string)` |
| `fn handleReadFailure()` |
| `fn readFrame() -> WsFrame?` |
| `fn handleClose(payload: List<byte>)` |

### `class WsServer`

A TCP listener that upgrades each accepted connection with `WsConn.accept`. One accept at a time on the caller's thread; `serveOnceDetached` accepts, upgrades, and runs a handler on a new task so several workers can serve one listener concurrently.

| Member | Description |
| --- | --- |
| `fn serveOnceDetached(ms: int, handler: fn (WsConn)) -> Task?` | Accept and upgrade one connection on a new task, then run `handler` with it on that task. `none` when the server is already closed; the caller joins the task to wait for the connection to finish. Several detached workers may share one listener. |

Additional signatures:

| Member |
| --- |
| `constructor(listener: TcpListener, protocols: List<string>)` |
| `var listener: TcpListener` |
| `var protocols: List<string>` |
| `var error: NetError` |
| `var closed: bool` |
| `static fn bind(host: string, port: int, protocols: List<string>, err: NetError? = none) -> WsServer?` |
| `fn localPort() -> int` |
| `fn lastError() -> NetError` |
| `fn accept() -> WsConn?` |
| `fn acceptTimeout(ms: int) -> WsConn?` |
| `fn close()` |

### Functions

| Function | Description |
| --- | --- |
| `fn isValidCloseCode(code: int) -> bool` | A close code that may appear on the wire. 1004-1006 and 1015 are reserved for local use and must never be sent; application codes are 3000-4999. |
| `fn wsHostHeader(host: string, port: int) -> string` | `Host` header value for the handshake. IPv6 literals are bracketed; port 80 is omitted (the default for a plain `ws://` handshake). |
| `fn splitStartLine(line: List<byte>, allowMissingReason: bool) -> List<string>?` | Parse `a b c` or, for a response with no reason phrase, `a b`. |
| `fn acceptKey(clientKey: string) -> string` | RFC 6455 section 4.2.2 accept value for a client's `Sec-WebSocket-Key`. |
| `fn clientHandshakeText(host: string, port: int, path: string, key: string, protocol: string) -> string` | Client handshake request text. `key` must be the base64 of 16 random bytes; use `WsConn.over`/`WsConn.connect` unless a deterministic key is required. `protocol` may be empty. |
| `fn splitProtocols(value: string) -> List<string>` | Split a comma-separated header value, trimming OWS and preserving case (subprotocol names are case-sensitive). |
| `fn encodeFrame(opcode: int, payload: List<byte>, fin: bool, masked: bool, maskKey: List<byte>?) -> List<byte>?` | Encode one frame. `payload` is copied. A masked frame needs a 4-byte `maskKey`; control frames must be final and at most 125 bytes. |

Additional signatures:

| Function |
| --- |
| `fn isControlOpcode(opcode: int) -> bool` |
| `fn isValidOpcode(opcode: int) -> bool` |
| `fn isDataOpcode(opcode: int) -> bool` |
| `fn appendBe16(out: List<byte>, v: int)` |
| `fn readBe16(data: List<byte>) -> int` |
| `fn appendBe64(out: List<byte>, v: int)` |
| `fn applyMask(data: List<byte>, key: List<byte>) -> bool` |
| `fn normalizePath(path: string) -> string` |
| `fn parseDecimalStrict(text: string) -> int` |
| `fn serverAcceptText(accept: string, protocol: string) -> string` |
| `fn rejectHandshake(conn: Conn, status: int, reason: string, extra: string)` |
| `fn isClientKey(value: string) -> bool` |
| `fn offeredProtocols(h: HttpHeaders) -> List<string>` |
| `fn selectProtocol(h: HttpHeaders, supported: List<string>) -> string` |
| `fn readHeaderBlock(r: WsReader, used: int) -> HttpHeaders?` |
| `fn readRequestHead(r: WsReader) -> WsRequestHead?` |
| `fn readResponseHead(r: WsReader) -> WsResponseHead?` |
| `fn readPayloadLength(r: WsReader, len7: int) -> int?` |
| `fn readFrameHead(r: WsReader, expectMasked: bool, maxFrame: int) -> WsFrameHead?` |
| `fn decodeFrame(r: WsReader, expectMasked: bool, maxFrame: int) -> WsFrame?` |
| `fn closePayload(code: int, reason: string) -> List<byte>` |
| `fn parseClosePayload(data: List<byte>) -> WsClose?` |
| `fn closeReasonFor(code: int) -> string` |

