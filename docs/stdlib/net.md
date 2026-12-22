# Networking

Blocking TCP and UDP sockets, addresses, DNS, and connection options.

Modules on this page:

- [`std.net`](#std-net)

<a id="std-net"></a>
## `std.net`

Blocking TCP and UDP sockets, IPv4 and IPv6 addresses, DNS resolution, timeouts, socket options, and readiness polling.

```pkl
import * from std.net
```

### Example

```pkl
import * from std.net
import * from std.thread

fn main() {
    let listener = TcpListener.bind("127.0.0.1", 0).unwrap()
    let port = listener.localPort()
    let server = spawn(fn () {
        let conn = listener.accept().unwrap()
        let data = conn.readExact(4).unwrap()
        let _ = conn.writeAll(data)
        conn.close()
    })
    let client = TcpStream.connect("127.0.0.1", port).unwrap()
    let _ = client.writeAll(bytes("ping"))
    println(str(client.readExact(4).unwrapOr(bytes("?"))))
    client.close()
    server.join()
    listener.close()
}
```

Output:

```text
ping
```

### Name resolution

`resolveHost`, `resolve`, and `resolve4` resolve a host through the platform resolver. On POSIX the order is:

1. A numeric IPv4 or IPv6 literal, and `localhost`, without a query.
2. `/etc/hosts`.
3. Positive answers cached from earlier queries.
4. DNS.

The resolver reads `/etc/resolv.conf` for the search list and `ndots`. A name with fewer dots than `ndots` is tried with each search suffix before the absolute name; at or above the threshold the absolute name is tried first. A trailing dot forces the absolute name. The last `search` or `domain` line wins.

DNS queries go to up to three configured nameservers, IPv4 or IPv6. Each query uses UDP and retries over TCP when the response is truncated. A server gets two attempts with a 2 second timeout per attempt. Positive answers are cached for their TTL in a small fixed-size cache; `/etc/hosts` answers are not cached. A hosts entry that has no address of the requested family returns no data rather than falling through to DNS.

`reverseLookup` performs a PTR lookup. `resolve4` returns only the first IPv4 address; `resolve` pairs every address with the port. On Windows, resolution uses the OS resolver.

### Constants

| Name | Type | Description |
| --- | --- | --- |
| `ERR_NONE` | `int` | Portable error kinds (`NetError.kind`). |
| `READY_READ` | `int` | Readiness bits for `poll`/`waitReadable`. |
| `READ_CHUNK` | `int` | Default and maximum single read sizes. |
| `MAX_DATAGRAM` | `int` | Largest UDP payload accepted by `recvFrom` / `recv`. |

Additional signatures:

| Name | Type |
| --- | --- |
| `INVALID` | `int` |
| `SHUT_RD` | `int` |
| `SHUT_WR` | `int` |
| `SHUT_RDWR` | `int` |
| `ERR_OTHER` | `int` |
| `ERR_TIMEOUT` | `int` |
| `ERR_REFUSED` | `int` |
| `ERR_RESET` | `int` |
| `ERR_ABORTED` | `int` |
| `ERR_NOT_CONNECTED` | `int` |
| `ERR_ADDR_IN_USE` | `int` |
| `ERR_ADDR_NOT_AVAILABLE` | `int` |
| `ERR_UNREACHABLE` | `int` |
| `ERR_INTERRUPTED` | `int` |
| `ERR_WOULD_BLOCK` | `int` |
| `ERR_INVALID_INPUT` | `int` |
| `ERR_NOT_FOUND` | `int` |
| `ERR_CLOSED` | `int` |
| `ERR_TLS` | `int` |
| `ERR_PROTOCOL` | `int` |
| `ERR_TOO_LARGE` | `int` |
| `ERR_MESSAGE_SIZE` | `int` |
| `READY_WRITE` | `int` |
| `READY_ERROR` | `int` |
| `MAX_RESOLVE` | `int` |

### `class NetError`

A network failure: portable `kind` (ERR_*), raw OS `code` (0 when the failure did not come from the OS), and a human-readable `message`.

| Member | Description |
| --- | --- |
| `fn setOs(op: string, code: int)` | Record an OS error code for `op`. |

Additional signatures:

| Member |
| --- |
| `constructor()` |
| `var kind: int` |
| `var code: int` |
| `var message: string` |
| `fn set(kind: int, code: int, message: string)` |
| `fn copyFrom(other: NetError)` |
| `fn clear()` |
| `fn isSet() -> bool` |
| `fn isTimeout() -> bool` |
| `fn toString() -> string` |

### `class IpAddr`

An IPv4 or IPv6 address.

| Member | Description |
| --- | --- |
| `static fn v6Bytes(bs: List<int>) -> IpAddr?` | IPv6 from 16 bytes in network order. |
| `static fn parse(text: string) -> IpAddr?` | Parse a numeric IPv4 ("a.b.c.d") or IPv6 ("::1", "fe80::1:2", "::ffff:1.2.3.4") literal. Zone ids ("%eth0") are rejected. |
| `fn octets() -> List<int>` | Address bytes in network order (4 or 16 entries). |

Additional signatures:

| Member |
| --- |
| `constructor(family: int, w0: int, w1: int)` |
| `var family: int` |
| `var w0: int` |
| `var w1: int` |
| `static fn v4(a: int, b: int, c: int, d: int) -> IpAddr` |
| `static fn localhost4() -> IpAddr` |
| `static fn any4() -> IpAddr` |
| `static fn localhost6() -> IpAddr` |
| `static fn any6() -> IpAddr` |
| `fn isV4() -> bool` |
| `fn isV6() -> bool` |
| `fn isLoopback() -> bool` |
| `fn isUnspecified() -> bool` |
| `fn equals(o: IpAddr) -> bool` |
| `fn toString() -> string` |

### `class SocketAddr`

An IP address plus a port.

| Member | Description |
| --- | --- |
| `static fn parse(text: string) -> SocketAddr?` | Parse "a.b.c.d:port" or "[v6]:port" (numeric only; see `resolve`). |

Additional signatures:

| Member |
| --- |
| `constructor(ip: IpAddr, port: int)` |
| `var ip: IpAddr` |
| `var port: int` |
| `fn toString() -> string` |

### `class HostPort`

| Member |
| --- |
| `constructor(host: string, port: int)` |
| `var host: string` |
| `var port: int` |

### `interface Conn`

A connected, reliable, ordered byte stream.

| Member | Description |
| --- | --- |
| `fn readSome(max: int) -> List<byte>?` | Up to `max` bytes: none on error (see `lastError`), empty on EOF. |
| `fn writeAll(data: List<byte>) -> bool` | Write every byte, retrying partial writes. False on error. |
| `fn setRecvTimeoutMs(ms: int) -> bool` | Bound blocking reads; 0 disables the bound. |
| `fn lastError() -> NetError` | The error recorded by the last failing call. |

Additional signatures:

| Member |
| --- |
| `fn close()` |

### `class TcpStream implements Conn`

| Member | Description |
| --- | --- |
| `static fn connect(host: string, port: int, timeoutMs: int = 0, err: NetError? = none) -> TcpStream?` | Connect to `host:port`. `host` may be a name (resolved through DNS), an IPv4 or an IPv6 literal. Every resolved address is tried in order. `timeoutMs > 0` bounds each attempt. |
| `static fn connectTo(target: string, timeoutMs: int = 0, err: NetError? = none) -> TcpStream?` | Connect to "host:port" / "[v6]:port". |
| `fn readSome(max: int) -> List<byte>?` | Up to `max` bytes. none on error (`error` says why), empty on EOF. Interrupted calls are retried. |
| `fn read(n: int) -> List<byte>` | Legacy: up to n bytes; empty on EOF *or* error. |
| `fn readExact(n: int) -> List<byte>?` | Exactly n bytes, or none on EOF/error before n bytes. |
| `fn write(data: List<byte>) -> int` | One send call; returns bytes accepted by the OS (may be fewer than `len(data)`), or -1 on error. |
| `fn writeAll(data: List<byte>) -> bool` | Write every byte, continuing after partial sends. |
| `fn readAll(maxTotal: int) -> List<byte>` | Read until EOF, error, or `maxTotal` bytes (default 1 MiB). |
| `fn waitReadable(ms: int) -> bool` | Wait up to `ms` (< 0 = forever) for readable data or EOF. |
| `fn available() -> int` | Bytes that can be read right now without blocking (-1 on error). |
| `fn close()` | Idempotent close; releases the OS handle. |
| `fn shutdown(how: int) -> int` | Half-close: SHUT_RD, SHUT_WR or SHUT_RDWR. Returns 0 or -1. |
| `fn setRecvTimeoutMs(ms: int) -> bool` | Bound blocking reads (0 = no bound). A timed-out read fails with ERR_TIMEOUT and leaves the stream usable. |
| `fn setNonBlocking(on: bool) -> bool` | Non-blocking mode: reads/writes that cannot proceed fail with ERR_WOULD_BLOCK instead of waiting. |

Additional signatures:

| Member |
| --- |
| `constructor(fd: int)` |
| `var fd: int` |
| `var closed: bool` |
| `var error: NetError` |
| `static fn connectAddr(addr: SocketAddr, timeoutMs: int = 0, err: NetError? = none) -> TcpStream?` |
| `fn lastError() -> NetError` |
| `fn isClosed() -> bool` |
| `fn failClosed(op: string)` |
| `fn writeText(text: string) -> bool` |
| `fn readText(maxTotal: int) -> string` |
| `fn localSocketAddr() -> SocketAddr?` |
| `fn peerSocketAddr() -> SocketAddr?` |
| `fn localPort() -> int` |
| `fn peerPort() -> int` |
| `fn localHost() -> string?` |
| `fn peerHost() -> string?` |
| `fn localAddr() -> string?` |
| `fn peerAddr() -> string?` |
| `fn setNoDelay(on: bool) -> bool` |
| `fn setKeepAlive(on: bool) -> bool` |
| `fn setSendTimeoutMs(ms: int) -> bool` |
| `fn setRecvBufferSize(bytes: int) -> bool` |
| `fn setSendBufferSize(bytes: int) -> bool` |

### `class TcpListener`

| Member | Description |
| --- | --- |
| `static fn bind(host: string, port: int, err: NetError? = none) -> TcpListener?` | Bind `host:port` and listen. `host` is a literal or a name ("0.0.0.0", "::", "localhost", ...). Port 0 picks an ephemeral port. |
| `static fn bindTo(target: string, err: NetError? = none) -> TcpListener?` | Bind "host:port" / "[v6]:port". |
| `fn accept() -> TcpStream?` | Accept one connection (blocking). |
| `fn acceptTimeout(ms: int) -> TcpStream?` | Accept, waiting at most `ms`; none with ERR_TIMEOUT when nobody came. |

Additional signatures:

| Member |
| --- |
| `constructor(fd: int)` |
| `var fd: int` |
| `var closed: bool` |
| `var error: NetError` |
| `static fn bindAddr(addr: SocketAddr, backlog: int = 128, err: NetError? = none) -> TcpListener?` |
| `fn lastError() -> NetError` |
| `fn localSocketAddr() -> SocketAddr?` |
| `fn localPort() -> int` |
| `fn localHost() -> string?` |
| `fn localAddr() -> string?` |
| `fn close()` |

### `class UdpDatagram`

| Member |
| --- |
| `constructor(data: List<byte>, sender: SocketAddr)` |
| `var data: List<byte>` |
| `var host: string` |
| `var port: int` |
| `var sender: SocketAddr` |

### `class UdpSocket`

| Member | Description |
| --- | --- |
| `static fn bind(host: string, port: int, err: NetError? = none) -> UdpSocket?` | Bind `host:port` (literal or name). Port 0 picks an ephemeral port. |
| `fn connect(host: string, port: int) -> bool` | Fix the default peer so `send`/`recv` can be used. |
| `fn send(data: List<byte>) -> int` | Send one datagram to the connected peer. Bytes sent or -1. |
| `fn recv(max: int) -> List<byte>?` | One datagram from the connected peer (at most `max` bytes; the rest of a larger datagram is discarded by the OS and reported as an error). |
| `fn sendTo(data: List<byte>, host: string, port: int) -> int` | Send one datagram to host:port. Bytes sent or -1 (`error` says why). |
| `fn recvFrom(max: int) -> UdpDatagram?` | Receive one datagram (blocking unless a timeout is set). |

Additional signatures:

| Member |
| --- |
| `constructor(fd: int, family: int)` |
| `var fd: int` |
| `var closed: bool` |
| `var family: int` |
| `var error: NetError` |
| `static fn bindAddr(addr: SocketAddr, err: NetError? = none) -> UdpSocket?` |
| `fn lastError() -> NetError` |
| `fn target(host: string, port: int) -> SocketAddr?` |
| `fn setBroadcast(on: bool) -> bool` |
| `fn setRecvTimeoutMs(ms: int) -> bool` |
| `fn setSendTimeoutMs(ms: int) -> bool` |
| `fn sendToAddr(data: List<byte>, addr: SocketAddr) -> int` |
| `fn waitReadable(ms: int) -> bool` |
| `fn localSocketAddr() -> SocketAddr?` |
| `fn localPort() -> int` |
| `fn localHost() -> string?` |
| `fn close()` |

### Functions

| Function | Description |
| --- | --- |
| `fn rawAlloc(n: int) -> int` | Allocate a zeroed raw buffer of at least `n` bytes (always >= 8). |
| `fn rawWrite(p: int, at: int, data: List<byte>, off: int, n: int)` | Copy `n` bytes of `data` starting at `off` into the raw buffer `p` at byte offset `at`. |
| `fn rawFromBytes(data: List<byte>, off: int, n: int) -> int` | Fresh raw buffer holding `data[off .. off + n]`. |
| `fn rawAppend(out: List<byte>, p: int, at: int, n: int)` | Append `n` bytes of raw buffer `p` (from byte offset `at`) to `out`. |
| `fn rawCString(s: string) -> int` | NUL-terminated copy of `s` for C APIs. |
| `fn randomBytes(n: int) -> List<byte>?` | `n` bytes from the OS cryptographically secure random generator. |
| `fn parseIPv6(text: string) -> IpAddr?` | Parse an IPv6 literal (no brackets, no zone id). |
| `fn splitHostPort(text: string) -> HostPort?` | Split "host:port", "[v6]:port" into its parts. The port must be 0..65535. |
| `fn parsePort(text: string) -> int` | Decimal port 0..65535, or -1. |
| `fn parseIPv4(host: string) -> List<int>?` | Parse numeric IPv4 dotted quad "a.b.c.d" into [a,b,c,d], or none. |
| `fn isIPv4(host: string) -> bool` | True for a valid numeric IPv4 dotted quad. |
| `fn isIPv6(host: string) -> bool` | True for a valid numeric IPv6 literal. |
| `fn formatAddr(host: string, port: int) -> string` | Format host:port (brackets an IPv6 literal). |
| `fn resolveHost(host: string, family: int = 0, err: NetError? = none) -> List<IpAddr>?` | Resolve `host` to its addresses through the platform resolver. Numeric literals resolve to themselves without a lookup. `family` is 0 (any), 4 or 6. Duplicates are removed; resolver order is kept. On failure returns none and fills `err` (kind ERR_NOT_FOUND for an unknown name). |
| `fn resolve(host: string, port: int, family: int = 0, err: NetError? = none) -> List<SocketAddr>?` | Resolve `host` and pair every address with `port`. |
| `fn reverseLookup(ip: IpAddr, err: NetError? = none) -> string?` | Reverse lookup (PTR) of `ip`. Returns none when no name is registered. |
| `fn resolve4(host: string) -> string?` | Legacy: resolve to the first IPv4 address string, or none. |
| `fn resolve4Octets(host: string) -> List<int>?` | Legacy: resolve host to [a,b,c,d] octets, or none. |
| `fn lastError() -> int` | Last OS network error code of this thread (legacy; prefer `NetError`). |

Additional signatures:

| Function |
| --- |
| `fn kindName(kind: int) -> string` |
| `fn sinkSet(err: NetError?, kind: int, code: int, message: string)` |
| `fn sinkCopy(err: NetError?, src: NetError)` |
| `fn rawFree(p: int)` |
| `fn rawGetByte(p: int, i: int) -> int` |
| `fn rawPutByte(p: int, i: int, v: int)` |
| `fn rawToBytes(p: int, n: int) -> List<byte>` |
| `fn hexDigit(v: int) -> string` |
| `fn hexVal(ch: int) -> int` |
| `fn hexGroup(v: int) -> string` |
| `fn sliceStr(s: string, start: int, end: int) -> string` |
| `fn ipv4ToString(a: int, b: int, c: int, d: int) -> string` |
| `fn metaAddr(meta: int) -> SocketAddr` |
| `fn endpointOf(fd: int, peer: bool, e: NetError) -> SocketAddr?` |
| `fn optResult(rc: int, e: NetError, what: string) -> bool` |
| `fn onOff(on: bool) -> int` |

