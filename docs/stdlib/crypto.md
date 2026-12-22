# Cryptography

Hashes, HMAC, constant-time comparison, and OS randomness.

Modules on this page:

- [`std.crypto`](#std-crypto)

<a id="std-crypto"></a>
## `std.crypto`

SHA-1, SHA-256, HMAC-SHA256, constant-time comparison, and OS randomness.

```pkl
import * from std.crypto
```

### Example

```pkl
import { sha256, constantTimeEquals } from std.crypto
import { encode } from std.encoding.hex

fn main() {
    let digest = sha256(bytes("abc"))
    println(encode(digest))
    println(str(len(digest)))
    println(str(constantTimeEquals(digest, digest)))
}
```

Output:

```text
ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad
32
true
```

### Constants

| Name | Type | Description |
| --- | --- | --- |
| `SHA1_K0` | `int` | SHA-1 round constants. |
| `SHA256_K` | `List<int>` | SHA-256 round constants (FIPS 180-4). |

Additional signatures:

| Name | Type |
| --- | --- |
| `MASK32` | `int` |
| `SHA1_K1` | `int` |
| `SHA1_K2` | `int` |
| `SHA1_K3` | `int` |

### Functions

| Function | Description |
| --- | --- |
| `fn pad64(data: List<byte>) -> List<byte>` | Append `data` plus MD-style padding: 0x80, zeros to a 56-byte boundary, then the 64-bit big-endian bit length. Works for SHA-1 and SHA-256. |
| `fn sha1(data: List<byte>) -> List<byte>` | SHA-1 digest of `data` (20 bytes). |
| `fn sha256(data: List<byte>) -> List<byte>` | SHA-256 digest of `data` (32 bytes). |
| `fn hmacSha256(key: List<byte>, data: List<byte>) -> List<byte>` | HMAC-SHA256 (RFC 2104). Keys longer than the 64-byte block are hashed. |
| `fn constantTimeEquals(a: List<byte>, b: List<byte>) -> bool` | Length-independent comparison for MACs and tokens. Leaks nothing beyond whether the lengths differ (which callers already know). |
| `fn rawAlloc(n: int) -> int` | Allocate a zeroed raw buffer of at least `n` bytes (always >= 8). |
| `fn randomBytes(n: int) -> List<byte>?` | `n` bytes from the OS cryptographically secure random generator. `n == 0` returns an empty list; `n < 0` returns none. |

Additional signatures:

| Function |
| --- |
| `fn rotl32(x: int, n: int) -> int` |
| `fn rotr32(x: int, n: int) -> int` |
| `fn readBe32(d: List<byte>, at: int) -> int` |
| `fn appendBe32(out: List<byte>, v: int)` |
| `fn rawFree(p: int)` |
| `fn rawToBytes(p: int, n: int) -> List<byte>` |

