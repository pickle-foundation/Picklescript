# Cryptography

Hashes, HMAC, HKDF, constant-time comparison, raw-buffer wiping, and OS randomness.

Modules on this page:

- [`std.crypto`](#std-crypto)

<a id="std-crypto"></a>
## `std.crypto`

Portable cryptographic primitives: SHA-1 (compatibility only), SHA-256,
SHA-384, SHA-512, HMAC, HKDF-SHA256/512, Ed25519 signature verification,
constant-time comparison, best-effort raw-buffer wiping, and OS-backed
randomness.

```pkl
import * from std.crypto
```

The hash, HMAC, and HKDF implementations are ordinary PickleScript code, so
they behave identically on every target. Streaming classes keep one hash state
and at most one input block, so hashing a large stream does not copy or buffer
the whole input. Only the random generator is platform-backed: it uses
`BCryptGenRandom` on Windows and `getrandom` on POSIX.

### Security notes

- **Scope.** These are protocol primitives, not a TLS implementation, password
  hashing scheme, or general secret-memory library. Use `std.tls` for TLS, and
  a dedicated password-hashing construction when you need one.
- **SHA-1 compatibility.** `Sha1` and `sha1` are provided for existing
  protocols such as the WebSocket handshake. Do not use SHA-1 for new
  signatures or MACs.
- **Constant-time behavior.** SHA-1, SHA-256, SHA-384, SHA-512, HMAC, and HKDF
  have no secret-dependent branches, table lookups, or memory accesses. Their
  running time and memory access pattern depend only on input lengths, which
  are treated as public, and compression rounds always execute in full.
  `constantTimeEquals` treats lengths as public: unequal lengths return `false`
  immediately, while equal-length inputs scan every byte without an early exit,
  so the position of a mismatch does not change the loop. `secureZero` and
  `randomBytes` take time proportional to the requested byte count.
- **Ed25519 verification.** `ed25519Verify` checks a 32-byte public key, a
  64-byte RFC 8032 signature, and an arbitrary message. It rejects malformed
  lengths, non-canonical point encodings, an out-of-range `S` scalar, and a
  failed verification equation. Verification inputs are public, so the scalar
  multiplication loop is not required to hide the scalar bits. Signing is not
  provided here; release and package tooling keeps the private key.
- **Secret memory.** Managed lists and strings can be copied by the garbage
  collector or the compiler. `secureZero` is a best-effort wipe for raw buffers
  allocated with `rawAlloc` or `alloc`; it cannot promise that every managed
  copy is erased. Avoid keeping long-lived secrets in managed values when you
  need reliable erasure.
- **Randomness limits.** `randomBytes` returns `none` for a negative request,
  a request above `MAX_RANDOM_BYTES` (16 MiB), or an OS generator failure. A
  zero-length request returns `some` with an empty list. The raw staging buffer
  is wiped before it is freed.
- **HKDF limits.** `hkdfSha256Expand` and `hkdfSha512Expand` return `none` for
  a negative length or a length above their RFC 5869 cap (`HKDF_SHA256_MAX` is
  8160, `HKDF_SHA512_MAX` is 16320). A zero length returns `some` with an empty
  list.

### Validation

Known-answer tests in `tests/stdlib/crypto_test.pkl` cover FIPS 180-4,
RFC 4231, RFC 5869, and RFC 8032 vectors; empty, one-byte, block-boundary, and
multi-megabyte inputs; every chunk composition of small inputs; randomized
chunk sequences; and malformed Ed25519 inputs. `tools/parity/crypto_diff.py`
compares the implementation in both directions against Python `hashlib`,
`hmac`, and an RFC 5869 HKDF reference, and emits a standalone probe that runs
the same vectors on every target. `tools/parity/ed25519_diff.py` checks valid,
tampered, structurally malformed, and fuzzed signatures against OpenSSL.

### Example

```pkl
import {
    Sha256, sha256, hmacSha256, hkdfSha256,
    constantTimeEquals, randomBytes
} from std.crypto
import { encode as hexEncode } from std.encoding.hex

fn main() {
    let digest = sha256(bytes("abc"))
    println(hexEncode(digest))
    let stream = Sha256()
    stream.update(bytes("a"))
    stream.update(bytes("bc"))
    println(str(constantTimeEquals(digest, stream.finish())))
    println(hexEncode(hmacSha256(bytes("key"), bytes("message"))))
    match (hkdfSha256(bytes("salt"), bytes("input key"), bytes("info"), 16)) {
        case some(okm) -> println(hexEncode(okm))
        case none -> println("hkdf failed")
    }
    match (randomBytes(8)) {
        case some(b) -> println(str(len(b)))
        case none -> println("random failed")
    }
}
```

Output (the final line is the requested length; the random bytes themselves are
not printed):

```text
ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad
true
6e9ef29b75fffc5b7abae527d58fdadb2fe42e7219011976917343065f58ed4a
a55ecbb7581875a5a23aaee7f492ec48
8
```

### Constants

| Name | Type | Description |
| --- | --- | --- |
| `MAX_RANDOM_BYTES` | `int` | Largest single `randomBytes` request in bytes (16 MiB, 16777216). |
| `HKDF_SHA256_MAX` | `int` | Largest HKDF-SHA256 output in bytes (255 * 32 = 8160). |
| `HKDF_SHA512_MAX` | `int` | Largest HKDF-SHA512 output in bytes (255 * 64 = 16320). |

### Hash classes

Each class exposes `update(data: List<byte>)` and `finish() -> List<byte>`.
`finish` returns the digest and is repeatable without an intervening `update`;
the input list is never mutated.

| Class | Digest size | Description |
| --- | --- | --- |
| `Sha1` | 20 bytes | Incremental SHA-1. Compatibility only. |
| `Sha256` | 32 bytes | Incremental SHA-256. |
| `Sha384` | 48 bytes | Incremental SHA-384. |
| `Sha512` | 64 bytes | Incremental SHA-512. |

### Hash functions

| Function | Description |
| --- | --- |
| `fn sha1(data: List<byte>) -> List<byte>` | SHA-1 digest of `data` (20 bytes). Compatibility only. |
| `fn sha256(data: List<byte>) -> List<byte>` | SHA-256 digest of `data` (32 bytes). |
| `fn sha384(data: List<byte>) -> List<byte>` | SHA-384 digest of `data` (48 bytes). |
| `fn sha512(data: List<byte>) -> List<byte>` | SHA-512 digest of `data` (64 bytes). |

### HMAC classes

`HmacSha256(key)`, `HmacSha384(key)`, and `HmacSha512(key)` take the key once
and expose `update(data: List<byte>)` and `finish() -> List<byte>`. Keys longer
than the hash block size (64 bytes for SHA-256, 128 bytes for SHA-384 and
SHA-512) are hashed first as RFC 2104 requires. `finish` is repeatable without
an intervening `update`.

### HMAC functions

| Function | Description |
| --- | --- |
| `fn hmacSha256(key: List<byte>, data: List<byte>) -> List<byte>` | HMAC-SHA256 (RFC 2104). |
| `fn hmacSha384(key: List<byte>, data: List<byte>) -> List<byte>` | HMAC-SHA384 (RFC 2104). |
| `fn hmacSha512(key: List<byte>, data: List<byte>) -> List<byte>` | HMAC-SHA512 (RFC 2104). |

### HKDF functions

HKDF follows RFC 5869. An empty `salt` behaves as a string of hash-length zero
bytes, matching HMAC with an empty key. `extract` returns the pseudorandom key;
`expand` returns `none` outside the output length caps; the combined function
extracts then expands.

| Function | Description |
| --- | --- |
| `fn hkdfSha256Extract(salt: List<byte>, ikm: List<byte>) -> List<byte>` | HKDF-SHA256 extract step (32-byte PRK). |
| `fn hkdfSha256Expand(prk: List<byte>, info: List<byte>, length: int) -> List<byte>?` | HKDF-SHA256 expand step, 0 to 8160 bytes. |
| `fn hkdfSha256(salt: List<byte>, ikm: List<byte>, info: List<byte>, length: int) -> List<byte>?` | HKDF-SHA256 extract and expand, 0 to 8160 bytes. |
| `fn hkdfSha512Extract(salt: List<byte>, ikm: List<byte>) -> List<byte>` | HKDF-SHA512 extract step (64-byte PRK). |
| `fn hkdfSha512Expand(prk: List<byte>, info: List<byte>, length: int) -> List<byte>?` | HKDF-SHA512 expand step, 0 to 16320 bytes. |
| `fn hkdfSha512(salt: List<byte>, ikm: List<byte>, info: List<byte>, length: int) -> List<byte>?` | HKDF-SHA512 extract and expand, 0 to 16320 bytes. |

### Ed25519 verification

| Function | Description |
| --- | --- |
| `fn ed25519Verify(publicKey: List<byte>, message: List<byte>, signature: List<byte>) -> bool` | Verify an RFC 8032 Ed25519 signature over `message` with a 32-byte `publicKey` and a 64-byte `signature`. Returns `false` for malformed lengths, non-canonical encodings, an out-of-range `S` scalar, or a failed verification equation. |

### Comparison, raw buffers, and randomness

| Function | Description |
| --- | --- |
| `fn constantTimeEquals(a: List<byte>, b: List<byte>) -> bool` | Compare equal-length MACs or tokens without an early exit. Lengths are public: unequal lengths return `false` immediately; equal-length contents take the same time regardless of where they differ. |
| `fn rawAlloc(n: int) -> int` | Allocate a zeroed raw buffer of at least `n` bytes (always at least 8 bytes). Returns an address usable with `secureZero`, `rawToBytes`, and `rawFree`. |
| `fn rawToBytes(p: int, n: int) -> List<byte>` | Copy `n` bytes from raw buffer `p` into a managed byte list. |
| `fn rawFree(p: int)` | Free a raw buffer returned by `rawAlloc`; address 0 is a no-op. |
| `fn secureZero(p: int, n: int)` | Best-effort wipe of `n` bytes at raw address `p`, followed by a barrier so the compiler cannot elide the write. A zero address or non-positive length is a no-op. |
| `fn randomBytes(n: int) -> List<byte>?` | `n` bytes from the OS cryptographically secure random generator. Returns `some` for 0 to `MAX_RANDOM_BYTES` bytes; `none` for negative or oversized requests, or on generator failure. |
