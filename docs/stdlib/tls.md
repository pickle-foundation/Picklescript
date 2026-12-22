# TLS

TLS client and server connections over `std.net`, backed by the operating system provider.

TLS is available on Windows x64, Linux x86-64, and Linux AArch64. Windows uses Schannel; Linux uses the system `openssl` command-line tool over a local socket pair, so the host needs `openssl` on `PATH`. Certificate and hostname verification are on by default on both paths.

Modules on this page:

- [`std.tls`](#std-tls)

<a id="std-tls"></a>
## `std.tls`

TLS client and server connections over `std.net`, backed by the operating system provider.

```pkl
import * from std.tls
```

### Constants

| Name | Type | Description |
| --- | --- | --- |
| `MAX_READ` | `int` | Largest single `readSome` request. |

### `class TlsStream implements Conn`

| Member | Description |
| --- | --- |
| `static fn connect(host: string, port: int, timeoutMs: int = 0, verify: bool = true, err: NetError? = none) -> TlsStream?` | Connect to `host:port` and start TLS. `host` is both the SNI name and the name checked against the peer certificate. `timeoutMs > 0` bounds each TCP attempt only. |
| `static fn wrap(inner: TcpStream, host: string, verify: bool = true, err: NetError? = none) -> TlsStream?` | Start TLS over an already-connected TCP stream. On failure the stream is closed and the reason is recorded in `err` (when supplied). |
| `static fn accept(inner: TcpStream, pfx: List<byte>, password: string, err: NetError? = none) -> TlsStream?` | Start TLS on the server side of an accepted TCP stream. `pfx` is a PKCS#12 (PFX) blob holding the server certificate and its private key; `password` unlocks it. On failure the stream is closed and the reason is recorded in `err` (when supplied). Server streams have no host name, so `hostName()` is empty. |
| `fn readSome(max: int) -> List<byte>?` | Up to `max` plaintext bytes. none on error, empty on orderly EOF. |
| `fn read(n: int) -> List<byte>` | Legacy: up to n bytes; empty on EOF *or* error. |
| `fn readExact(n: int) -> List<byte>?` | Exactly n bytes, or none on EOF/error before n bytes. |
| `fn readAll(maxTotal: int) -> List<byte>` | Read until EOF, error, or `maxTotal` bytes (default 1 MiB). |
| `fn writeAll(data: List<byte>) -> bool` | Write every byte of `data` as one or more TLS records. |
| `fn setRecvTimeoutMs(ms: int) -> bool` | Bound blocking reads (0 = no bound). Forwarded to the TCP socket. |
| `fn close()` | Best-effort close_notify, then release the TLS state and the TCP stream. Idempotent. |
| `fn recordAbiError(op: string)` | Record the platform failure as a portable `NetError`. |

Additional signatures:

| Member |
| --- |
| `constructor(inner: TcpStream, handle: int, host: string)` |
| `var inner: TcpStream` |
| `var handle: int` |
| `var error: NetError` |
| `var closed: bool` |
| `var host: string` |
| `fn lastError() -> NetError` |
| `fn isClosed() -> bool` |
| `fn hostName() -> string` |
| `fn failClosed(op: string)` |
| `fn readText(maxTotal: int) -> string` |
| `fn writeText(text: string) -> bool` |
| `fn peerAddr() -> string?` |
| `fn localAddr() -> string?` |

### Functions

| Function | Description |
| --- | --- |
| `fn connectError(host: string) -> NetError` | The `NetError` for a failed `tlsClientConnect`. |
| `fn acceptError() -> NetError` | The `NetError` for a failed `tlsServerAccept`. |
| `fn credDetailName(detail: int) -> string` | Human-readable name for a credential failure. |

Additional signatures:

| Function |
| --- |
| `fn rawAlloc(n: int) -> int` |
| `fn rawFree(p: int)` |
| `fn rawPutByte(p: int, i: int, v: int)` |
| `fn rawAppend(out: List<byte>, p: int, at: int, n: int)` |
| `fn rawToBytes(p: int, n: int) -> List<byte>` |
| `fn rawFromBytes(data: List<byte>, off: int, n: int) -> int` |
| `fn hex32(v: int) -> string` |
| `fn stageName(stage: int) -> string` |

