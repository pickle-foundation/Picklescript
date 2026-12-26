#!/usr/bin/env python3
"""Differential and fuzz validation harness for std.crypto.

The harness generates a PickleScript program from a Python reference built on
hashlib, hmac, and an RFC 5869 HKDF loop. The generated program carries:

  * official FIPS 180-4, RFC 4231, RFC 6455, and RFC 5869 vectors;
  * empty, one-byte, block-boundary (SHA-1/256 64-byte, SHA-384/512 128-byte),
    and multi-megabyte inputs;
  * every positive-chunk split of small inputs;
  * boundary and randomized HMAC key lengths;
  * HKDF extract/expand/combined outputs, output-length caps, and none returns;
  * robustness checks for randomBytes caps, constantTimeEquals, and secureZero;
  * generated fuzz cases with random lengths and chunk sequences, including
    zero-length updates.

Every digest is checked inline against the Python reference, and the program
also prints each computed digest as an OUT line that this script verifies with
the reference again. That covers both directions: reference-generated vectors
checked by the Pickle implementation, and Pickle-generated results checked by
the reference.

Usage (from the repository root):

  python tools/parity/crypto_diff.py [--compiler dist/pklc.exe]
  python tools/parity/crypto_diff.py --emit build/crypto_diff.pkl

The dev host needs Python 3 for the reference. The generated PickleScript
program is standalone, so a source emitted with --emit can be cross-built for
another target and run there; exit 0 and the CRYPTO DIFF OK line mean every
inline vector matched. Use --long-bytes 0 or a smaller value when a target is
run under qemu.
"""

from __future__ import annotations

import argparse
import hashlib
import hmac
import os
import random
import shlex
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]

HASH_MODULES = {
    "sha1": hashlib.sha1,
    "sha256": hashlib.sha256,
    "sha384": hashlib.sha384,
    "sha512": hashlib.sha512,
}
HMAC_MODULES = {
    "hmac256": (hashlib.sha256, 64),
    "hmac384": (hashlib.sha384, 128),
    "hmac512": (hashlib.sha512, 128),
}
HMAC_FN = {"hmac256": "hmacSha256", "hmac384": "hmacSha384", "hmac512": "hmacSha512"}
BLOCK_SIZE = {"sha1": 64, "sha256": 64, "sha384": 128, "sha512": 128}
HKDF_HASH = {"sha256": "sha256", "sha512": "sha512"}
HKDF_MAX = {"sha256": 255 * 32, "sha512": 255 * 64}


def data_bytes(n: int, tag: int) -> bytes:
    """Deterministic input shared with the generated Pickle dataBytes()."""
    out = bytearray(n)
    for i in range(n):
        out[i] = ((i * 131 + tag * 17) ^ (i >> 5)) & 0xFF
    return bytes(out)


def hkdf_extract(hash_name: str, salt: bytes, ikm: bytes) -> bytes:
    mod = HASH_MODULES[hash_name]
    if not salt:
        salt = b"\x00" * mod().digest_size
    return hmac.new(salt, ikm, mod).digest()


def hkdf_expand(hash_name: str, prk: bytes, info: bytes, length: int) -> bytes:
    mod = HASH_MODULES[hash_name]
    t = b""
    out = bytearray()
    counter = 1
    while len(out) < length:
        t = hmac.new(prk, t + info + bytes([counter]), mod).digest()
        out.extend(t)
        counter += 1
    return bytes(out[:length])


def hkdf_combined(hash_name: str, salt: bytes, ikm: bytes, info: bytes, length: int) -> bytes:
    return hkdf_expand(hash_name, hkdf_extract(hash_name, salt, ikm), info, length)


def check_python_reference() -> None:
    """Fail fast if the Python reference itself is wrong."""
    assert hashlib.sha256(b"abc").hexdigest() == (
        "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    )
    assert hashlib.sha384(b"abc").hexdigest() == (
        "cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed"
        "8086072ba1e7cc2358baeca134c825a7"
    )
    assert hashlib.sha512(b"abc").hexdigest() == (
        "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a"
        "2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f"
    )
    assert hmac.new(b"\x0b" * 20, b"Hi There", hashlib.sha256).hexdigest() == (
        "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7"
    )
    # RFC 5869 test case 1.
    okm = hkdf_combined("sha256", bytes(range(13)), b"\x0b" * 22, bytes(range(0xF0, 0xFA)), 42)
    assert okm.hex() == (
        "3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf"
        "34007208d5b887185865"
    )


class Program:
    def __init__(self) -> None:
        self.cases: list[list[str]] = []
        self.expected: dict[str, str] = {}
        self.counter = 0
        self.tag = 0

    def fresh(self, base: str) -> str:
        self.counter += 1
        return f"{base}{self.counter}"

    def label(self, base: str) -> str:
        self.counter += 1
        return f"{base}.{self.counter}"

    def begin_case(self) -> None:
        self.cases.append([])

    def add(self, text: str) -> None:
        if not self.cases:
            self.cases.append([])
        self.cases[-1].append(text)

    def expr_bytes(self, data: bytes) -> str:
        if len(data) == 0:
            return 'bytes("")'
        return f'fromHex("{data.hex()}")'

    def cuts_literal(self, cuts: list[int]) -> str:
        if not cuts:
            return "List<int>()"
        return "[" + ", ".join(str(c) for c in cuts) + "]"

    def emit_known_hash(self, algo: str, name: str, data: bytes, *, stream: bool = True) -> None:
        self.begin_case()
        want = HASH_MODULES[algo](data).hexdigest()
        var = self.fresh("kd")
        self.add(f"    let {var} = {self.expr_bytes(data)}")
        label = self.label(f"known.{algo}.{name}")
        self.expected[label] = want
        self.add(f'    checkBytes("{label}", {algo}({var}), "{want}")')
        if stream:
            cut_label = self.label(f"known.{algo}.{name}.stream")
            cuts = [] if len(data) == 0 else [1, len(data)]
            self.expected[cut_label] = want
            self.add(f'    checkBytes("{cut_label}", streamHash("{algo}", {var}, {self.cuts_literal(cuts)}), "{want}")')

    def emit_hash_case(self, prefix: str, algo: str, data: bytes, cuts: list[int]) -> None:
        self.begin_case()
        want = HASH_MODULES[algo](data).hexdigest()
        var = self.fresh("hd")
        self.add(f"    let {var} = dataBytes({len(data)}, {self.tag})")
        label = self.label(f"{prefix}.{algo}.{len(data)}")
        self.expected[label + ".one"] = want
        self.add(f'    checkBytes("{label}.one", {algo}({var}), "{want}")')
        self.expected[label + ".stream"] = want
        self.add(f'    checkBytes("{label}.stream", streamHash("{algo}", {var}, {self.cuts_literal(cuts)}), "{want}")')

    def emit_hmac_case(self, prefix: str, algo: str, key: bytes, msg: bytes, cuts: list[int]) -> None:
        self.begin_case()
        mod, _block = HMAC_MODULES[algo]
        want = hmac.new(key, msg, mod).hexdigest()
        kvar = self.fresh("hk")
        mvar = self.fresh("hm")
        self.add(f"    let {kvar} = {self.expr_bytes(key)}")
        self.add(f"    let {mvar} = {self.expr_bytes(msg)}")
        label = self.label(f"{prefix}.{algo}.{len(key)}.{len(msg)}")
        self.expected[label + ".one"] = want
        self.add(f'    checkBytes("{label}.one", {HMAC_FN[algo]}({kvar}, {mvar}), "{want}")')
        self.expected[label + ".stream"] = want
        self.add(
            f'    checkBytes("{label}.stream", streamHmac("{algo}", {kvar}, {mvar}, '
            f'{self.cuts_literal(cuts)}), "{want}")'
        )

    def emit_hkdf_case(
        self,
        prefix: str,
        algo: str,
        salt: bytes,
        ikm: bytes,
        info: bytes,
        length: int,
    ) -> None:
        self.begin_case()
        prk = hkdf_extract(algo, salt, ikm)
        okm = hkdf_expand(algo, prk, info, length)
        salt_var = self.fresh("hks")
        ikm_var = self.fresh("hki")
        info_var = self.fresh("hkn")
        prk_var = self.fresh("hkp")
        self.add(f"    let {salt_var} = {self.expr_bytes(salt)}")
        self.add(f"    let {ikm_var} = {self.expr_bytes(ikm)}")
        self.add(f"    let {info_var} = {self.expr_bytes(info)}")
        self.add(f'    let {prk_var} = refHkdfExtract("{algo}", {salt_var}, {ikm_var})')
        label = self.label(f"{prefix}.{algo}.{len(salt)}.{len(ikm)}.{len(info)}.{length}")
        self.expected[label + ".extract"] = prk.hex()
        self.add(f'    checkBytes("{label}.extract", {prk_var}, "{prk.hex()}")')
        self.expected[label + ".expand"] = okm.hex()
        self.add(
            f'    checkOptBytes("{label}.expand", '
            f'refHkdfExpand("{algo}", {prk_var}, {info_var}, {length}), "{okm.hex()}")'
        )
        self.expected[label + ".combined"] = okm.hex()
        self.add(
            f'    checkOptBytes("{label}.combined", '
            f'refHkdf("{algo}", {salt_var}, {ikm_var}, {info_var}, {length}), "{okm.hex()}")'
        )

    def build(self, cases: int, seed: int, long_bytes: int) -> str:
        rng = random.Random(seed)
        self.cases = []
        self.expected = {}
        self.counter = 0

        # Official hash vectors.
        m2 = b"abcdefghbcdefghicdefghijdefghijkefghijklfghijklmghijklmnhijklmnoijklmnopjklmnopqklmnopqrlmnopqrsmnopqrstnopqrstu"
        handshake = b"dGhlIHNhbXBsZSBub25jZQ==258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
        for algo in ("sha1", "sha256", "sha384", "sha512"):
            self.emit_known_hash(algo, "empty", b"")
            self.emit_known_hash(algo, "abc", b"abc")
            self.emit_known_hash(algo, "two_block", m2)
        self.emit_known_hash("sha1", "websocket_handshake", handshake)

        # RFC 4231 HMAC vectors.
        rfc4231 = [
            ("case1", b"\x0b" * 20, b"Hi There"),
            ("case2", b"Jefe", b"what do ya want for nothing?"),
            ("case3", b"\xaa" * 20, b"\xdd" * 50),
            ("case4", bytes(range(1, 26)), b"\xcd" * 50),
            ("case6", b"\xaa" * 131, b"Test Using Larger Than Block-Size Key - Hash Key First"),
            (
                "case7",
                b"\xaa" * 131,
                b"This is a test using a larger than block-size key and a larger than block-size data. The key needs to be hashed before being used by the HMAC algorithm.",
            ),
        ]
        for algo in ("hmac256", "hmac384", "hmac512"):
            for name, key, msg in rfc4231:
                self.emit_hmac_case("known.rfc4231", algo, key, msg, [0, len(msg)])
            self.emit_hmac_case("known.empty", algo, b"", b"", [])
            self.emit_hmac_case("known.emptykey", algo, b"", b"abc", [1])

        # RFC 5869 HKDF-SHA256 vectors. SHA-512 has no RFC 5869 vectors, so its
        # coverage comes from the Python reference in the edge and fuzz cases.
        hkdf_rfc = [
            (
                "case1",
                bytes(range(13)),
                b"\x0b" * 22,
                bytes(range(0xF0, 0xFA)),
                42,
            ),
            (
                "case2",
                bytes(range(0x60, 0x60 + 80)),
                bytes(range(0x00, 80)),
                bytes(range(0xB0, 0xB0 + 80)),
                82,
            ),
            (
                "case3",
                b"",
                b"\x0b" * 22,
                b"",
                42,
            ),
        ]
        for name, salt, ikm, info, length in hkdf_rfc:
            self.emit_hkdf_case(f"known.rfc5869.{name}", "sha256", salt, ikm, info, length)
            self.emit_hkdf_case(f"known.zero_salt.{name}", "sha256", b"\x00" * 32, ikm, b"", length)

        # Edge hash lengths for every algorithm.
        edge_lengths = [
            0, 1, 2, 3, 7, 31, 32, 33, 54, 55, 56, 57, 63, 64, 65, 71,
            111, 112, 113, 127, 128, 129, 255, 256, 257, 1000, 4096,
        ]
        self.tag = 0
        for algo in ("sha1", "sha256", "sha384", "sha512"):
            block = BLOCK_SIZE[algo]
            for i, n in enumerate(edge_lengths):
                self.tag += 1
                tag = self.tag
                if i % 4 == 0:
                    cuts: list[int] = []
                elif i % 4 == 1:
                    cuts = list(range(block, n, block)) + [n]
                elif i % 4 == 2:
                    if n <= 129:
                        cuts = list(range(0, n + 1))
                    else:
                        cuts = [0] + list(range(1, n, 17)) + [n]
                else:
                    cuts = [0, n // 2, n // 2, n, n]
                    if n > 0:
                        cuts.append(1)
                    cuts = sorted(c for c in cuts if 0 <= c <= n)
                want = HASH_MODULES[algo](data_bytes(n, tag)).hexdigest()
                var = self.fresh("hd")
                self.begin_case()
                self.add(f"    let {var} = dataBytes({n}, {tag})")
                label = self.label(f"edge.{algo}.{n}")
                self.expected[label + ".one"] = want
                self.add(f'    checkBytes("{label}.one", {algo}({var}), "{want}")')
                self.expected[label + ".stream"] = want
                self.add(f'    checkBytes("{label}.stream", streamHash("{algo}", {var}, {self.cuts_literal(cuts)}), "{want}")')

        # Every positive-chunk split of lengths 0..6 for all four hashes.
        for algo in ("sha1", "sha256", "sha384", "sha512"):
            for n in range(0, 7):
                self.tag += 1
                tag = self.tag
                want = HASH_MODULES[algo](data_bytes(n, tag)).hexdigest()
                var = self.fresh("sp")
                self.begin_case()
                self.add(f"    let {var} = dataBytes({n}, {tag})")
                cuts_sets: list[list[int]] = []
                if n == 0:
                    cuts_sets.append([])
                else:
                    for mask in range(0, 1 << (n - 1)):
                        cuts = []
                        acc = 0
                        for pos in range(n - 1):
                            acc += 1
                            if mask & (1 << pos):
                                cuts.append(acc)
                        cuts_sets.append(cuts)
                for c_i, cuts in enumerate(cuts_sets):
                    label = self.label(f"splits.{algo}.{n}.{c_i}")
                    self.expected[label] = want
                    self.add(
                        f'    checkBytes("{label}", streamHash("{algo}", {var}, '
                        f'{self.cuts_literal(cuts)}), "{want}")'
                    )

        # HMAC boundary lengths for all three HMAC algorithms.
        key_lengths = [0, 1, 20, 63, 64, 65, 127, 128, 129, 131]
        msg_lengths = [0, 1, 55, 56, 64, 111, 112, 128, 129, 257]
        for algo in ("hmac256", "hmac384", "hmac512"):
            for k_i, klen in enumerate(key_lengths):
                for m_i, mlen in enumerate(msg_lengths):
                    self.tag += 1
                    tag = self.tag
                    key = data_bytes(klen, tag)
                    msg = data_bytes(mlen, tag + 5000)
                    if mlen <= 129 and (k_i + m_i) % 5 == 0:
                        cuts = list(range(0, mlen + 1))
                    else:
                        cuts = [0, mlen // 2, mlen // 2, mlen]
                        cuts = sorted(c for c in cuts if 0 <= c <= mlen)
                    self.emit_hmac_case("edge", algo, key, msg, cuts)

        # HKDF edge combinations.
        hkdf_edges = [
            (0, 22, 0, 0),
            (0, 22, 0, 42),
            (13, 22, 10, 42),
            (80, 80, 80, 82),
            (1, 1, 1, 1),
            (32, 32, 32, 64),
            (16, 0, 0, 32),
            (0, 0, 0, 16),
            (4, 7, 2, 255),
        ]
        for algo in ("sha256", "sha512"):
            for salt_len, ikm_len, info_len, out_len in hkdf_edges:
                self.tag += 1
                tag = self.tag
                self.emit_hkdf_case(
                    "edge",
                    algo,
                    data_bytes(salt_len, tag),
                    data_bytes(ikm_len, tag + 1),
                    data_bytes(info_len, tag + 2),
                    out_len,
                )
            # Maximum output length, checked through the SHA-256 of the output
            # so the generated source and stdout stay small.
            self.tag += 1
            tag = self.tag
            prk = data_bytes(32 if algo == "sha256" else 64, tag)
            info = data_bytes(13, tag + 1)
            maximum = HKDF_MAX[algo]
            okm = hkdf_expand(algo, prk, info, maximum)
            digest = hashlib.sha256(okm).hexdigest()
            pvar = self.fresh("mxp")
            ivar = self.fresh("mxi")
            self.begin_case()
            self.add(f"    let {pvar} = dataBytes({len(prk)}, {tag})")
            self.add(f"    let {ivar} = dataBytes({len(info)}, {tag + 1})")
            label = self.label(f"edge.{algo}.max")
            self.expected[label + ".digest"] = digest
            mvar = self.fresh("mxo")
            self.add(f"    let {mvar} = hkdfExpandRaw(\"{algo}\", {pvar}, {ivar}, {maximum})")
            self.add(f'    checkBool("{label}.len", len({mvar}) == {maximum}, true)')
            self.add(f'    checkBytes("{label}.digest", sha256({mvar}), "{digest}")')

        # Robustness checks: caps, none returns, constant-time equality,
        # secureZero, and randomBytes.
        for algo in ("sha256", "sha512"):
            self.tag += 1
            tag = self.tag
            pvar = self.fresh("cap")
            self.begin_case()
            self.add(f"    let {pvar} = dataBytes({32 if algo == 'sha256' else 64}, {tag})")
            self.add(f'    checkNoneOpt("cap.{algo}.neg", refHkdfExpand("{algo}", {pvar}, bytes(""), -1))')
            self.add(
                f'    checkNoneOpt("cap.{algo}.over", refHkdfExpand("{algo}", {pvar}, bytes(""), '
                f'{HKDF_MAX[algo] + 1}))'
            )
        self.begin_case()
        self.add('    let ctA = fromHex("00ff80")')
        self.add('    let ctB = fromHex("00ff80")')
        self.add('    let ctC = fromHex("00ff81")')
        self.add('    checkBool("cte.empty", constantTimeEquals(bytes(""), bytes("")), true)')
        self.add('    checkBool("cte.equal", constantTimeEquals(ctA, ctB), true)')
        self.add('    checkBool("cte.differ", constantTimeEquals(ctA, ctC), false)')
        self.add('    checkBool("cte.length", constantTimeEquals(bytes("abc"), bytes("ab")), false)')
        self.begin_case()
        self.add("    let z0 = rawAlloc(32)")
        self.add("    unsafe {")
        self.add("        let zwA = z0 as *int")
        self.add("        zwA[0] = 0x1122334455667788")
        self.add("        zwA[1] = -123456789")
        self.add("        zwA[2] = 42")
        self.add("        zwA[3] = 99")
        self.add("    }")
        self.add("    secureZero(z0, 16)")
        self.add("    unsafe {")
        self.add("        let zwB = z0 as *int")
        self.add('        checkBool("secureZero.word0", zwB[0] == 0, true)')
        self.add('        checkBool("secureZero.word1", zwB[1] == 0, true)')
        self.add('        checkBool("secureZero.word2", zwB[2] == 42, true)')
        self.add('        checkBool("secureZero.word3", zwB[3] == 99, true)')
        self.add("    }")
        self.add("    secureZero(z0, 0)")
        self.add("    secureZero(z0, -5)")
        self.add("    secureZero(0, 16)")
        self.add("    unsafe {")
        self.add("        let zwC = z0 as *int")
        self.add('        checkBool("secureZero.noop", zwC[2] == 42, true)')
        self.add("    }")
        self.add("    secureZero(z0, 32)")
        self.add("    unsafe {")
        self.add("        let zwD = z0 as *int")
        self.add('        checkBool("secureZero.all0", zwD[2] == 0, true)')
        self.add('        checkBool("secureZero.all1", zwD[3] == 0, true)')
        self.add("    }")
        self.add("    rawFree(z0)")
        self.begin_case()
        self.add('    checkBool("random.max", MAX_RANDOM_BYTES == 16777216, true)')
        self.add('    checkNoneOpt("random.neg", randomBytes(-1))')
        self.add('    checkNoneOpt("random.over", randomBytes(MAX_RANDOM_BYTES + 1))')
        self.add("    match (randomBytes(0)) {")
        self.add('        case some(b0) -> checkBool("random.zero", len(b0) == 0, true)')
        self.add('        case none -> checkBool("random.zero", false, true)')
        self.add("    }")
        self.add("    match (randomBytes(32)) {")
        self.add('        case some(r1) -> {')
        self.add('            checkBool("random.len", len(r1) == 32, true)')
        self.add("            match (randomBytes(32)) {")
        self.add('                case some(r2) -> checkBool("random.fresh", constantTimeEquals(r1, r2) == false, true)')
        self.add('                case none -> checkBool("random.fresh", false, true)')
        self.add("            }")
        self.add("        }")
        self.add('        case none -> checkBool("random.len", false, true)')
        self.add("    }")

        # RFC 8032 Ed25519 vectors and malformed inputs.
        self.begin_case()
        self.add('    let edPk1 = fromHex("d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a")')
        self.add('    let edSig1 = fromHex("e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b")')
        self.add('    checkBool("ed25519.rfc1", ed25519Verify(edPk1, bytes(""), edSig1), true)')
        self.add('    let edPk2 = fromHex("3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c")')
        self.add('    let edSig2 = fromHex("92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00")')
        self.add('    let edMsg2 = fromHex("72")')
        self.add('    checkBool("ed25519.rfc2", ed25519Verify(edPk2, edMsg2, edSig2), true)')
        self.add('    checkBool("ed25519.badmsg", ed25519Verify(edPk2, fromHex("73"), edSig2), false)')
        self.add('    checkBool("ed25519.badlen", ed25519Verify(edPk2, edMsg2, fromHex("00")), false)')
        self.begin_case()
        self.add('    let edPk3 = fromHex("fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025")')
        self.add('    let edSig3 = fromHex("6291d657deec24024827e69c3abe01a30ce548a284743a445e3680d7db5ac3ac18ff9b538d16f290ae67f760984dc6594a7c15e9716ed28dc027beceea1ec40a")')
        self.add('    checkBool("ed25519.rfc3", ed25519Verify(edPk3, fromHex("af82"), edSig3), true)')
        self.add('    let edPk4 = fromHex("ec172b93ad5e563bf4932c70e1245034c35467ef2efd4d64ebf819683467e2bf")')
        self.add('    let edSig4 = fromHex("dc2a4459e7369633a52b1bf277839a00201009a3efbf3ecb69bea2186c26b58909351fc9ac90b3ecfdfbc7c66431e0303dca179c138ac17ad9bef1177331a704")')
        self.add('    checkBool("ed25519.rfcshaabc", ed25519Verify(edPk4, sha512(bytes("abc")), edSig4), true)')
        self.add('    let edP = fromHex("edffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f")')
        self.add('    checkBool("ed25519.noncanon", ed25519Verify(edP, fromHex("af82"), edSig3), false)')

        # Generated fuzz cases: random lengths and random chunk sequences,
        # including zero-length chunks.
        for _ in range(cases):
            kind = rng.choice(["hash", "hash", "hmac", "hmac", "hkdf"])
            self.tag += 1
            tag = self.tag
            if kind == "hash":
                algo = rng.choice(["sha1", "sha256", "sha384", "sha512"])
                n = rng.choice([rng.randrange(0, 64), rng.randrange(0, 1024), rng.randrange(0, 8192)])
                cuts = random_cuts(rng, n)
                want = HASH_MODULES[algo](data_bytes(n, tag)).hexdigest()
                var = self.fresh("fh")
                self.begin_case()
                self.add(f"    let {var} = dataBytes({n}, {tag})")
                label = self.label(f"fuzz.hash.{algo}.{n}")
                self.expected[label + ".one"] = want
                self.add(f'    checkBytes("{label}.one", {algo}({var}), "{want}")')
                self.expected[label + ".stream"] = want
                self.add(f'    checkBytes("{label}.stream", streamHash("{algo}", {var}, {self.cuts_literal(cuts)}), "{want}")')
            elif kind == "hmac":
                algo = rng.choice(["hmac256", "hmac384", "hmac512"])
                klen = rng.choice([rng.randrange(0, 32), rng.randrange(0, 300), 64, 128])
                mlen = rng.choice([rng.randrange(0, 32), rng.randrange(0, 4096)])
                key = data_bytes(klen, tag)
                msg = data_bytes(mlen, tag + 100000)
                cuts = random_cuts(rng, mlen)
                self.emit_hmac_case("fuzz", algo, key, msg, cuts)
            else:
                algo = rng.choice(["sha256", "sha512"])
                slen = rng.choice([0, rng.randrange(0, 129)])
                ilen = rng.choice([0, rng.randrange(0, 129)])
                nlen = rng.choice([0, rng.randrange(0, 65)])
                length = rng.choice([0, 1, rng.randrange(0, 513)])
                self.emit_hkdf_case(
                    "fuzz",
                    algo,
                    data_bytes(slen, tag),
                    data_bytes(ilen, tag + 1),
                    data_bytes(nlen, tag + 2),
                    length,
                )

        # One multi-megabyte input per hash, when requested.
        if long_bytes > 0:
            for algo in ("sha1", "sha256", "sha384", "sha512"):
                self.tag += 1
                tag = self.tag
                data = data_bytes(long_bytes, tag)
                want = HASH_MODULES[algo](data).hexdigest()
                var = self.fresh("lg")
                self.begin_case()
                self.add(f"    let {var} = dataBytes({long_bytes}, {tag})")
                label = self.label(f"long.{algo}")
                self.expected[label] = want
                self.add(f'    checkBytes("{label}", {algo}({var}), "{want}")')
                cuts = [0, 1, 63, 64, 65, long_bytes // 2, long_bytes - 1, long_bytes]
                cuts = sorted(c for c in cuts if 0 <= c <= long_bytes)
                self.expected[label + ".stream"] = want
                self.add(f'    checkBytes("{label}.stream", streamHash("{algo}", {var}, {self.cuts_literal(cuts)}), "{want}")')

        preamble = '''module crypto_diff_generated

// Generated by tools/parity/crypto_diff.py. Do not edit by hand.

import {
    Sha1, Sha256, Sha384, Sha512,
    HmacSha256, HmacSha384, HmacSha512,
    sha1, sha256, sha384, sha512,
    hmacSha256, hmacSha384, hmacSha512,
    hkdfSha256, hkdfSha256Extract, hkdfSha256Expand,
    hkdfSha512, hkdfSha512Extract, hkdfSha512Expand,
    constantTimeEquals, secureZero, rawAlloc, rawFree,
    randomBytes, MAX_RANDOM_BYTES, HKDF_SHA256_MAX, HKDF_SHA512_MAX,
    ed25519Verify
} from std.crypto
import { encode as hexEncode, decode as hexDecode } from std.encoding.hex

var checks: int = 0
var failures: int = 0

fn fromHex(text: string) -> List<byte> {
    match (hexDecode(text)) {
        case some(b) -> b
        case none -> {
            failures = failures + 1
            println("FAIL bad hex input")
            bytes("")
        }
    }
}

fn dataBytes(n: int, tag: int) -> List<byte> {
    let out = bytes("")
    var i = 0
    while (i < n) {
        let v = ((i * 131) + (tag * 17)) ^ (i >> 5)
        out.push((v & 255) as byte)
        i = i + 1
    }
    out
}

fn sliceBytes(data: List<byte>, lo: int, hi: int) -> List<byte> {
    let out = bytes("")
    var i = lo
    while (i < hi) {
        out.push(data[i])
        i = i + 1
    }
    out
}

fn streamHash(algo: string, data: List<byte>, cuts: List<int>) -> List<byte> {
    if (algo == "sha1") {
        let h = Sha1()
        var prev = 0
        for (cut in cuts) {
            h.update(sliceBytes(data, prev, cut))
            prev = cut
        }
        h.update(sliceBytes(data, prev, len(data)))
        return h.finish()
    }
    if (algo == "sha256") {
        let h = Sha256()
        var prev = 0
        for (cut in cuts) {
            h.update(sliceBytes(data, prev, cut))
            prev = cut
        }
        h.update(sliceBytes(data, prev, len(data)))
        return h.finish()
    }
    if (algo == "sha384") {
        let h = Sha384()
        var prev = 0
        for (cut in cuts) {
            h.update(sliceBytes(data, prev, cut))
            prev = cut
        }
        h.update(sliceBytes(data, prev, len(data)))
        return h.finish()
    }
    let h = Sha512()
    var prev = 0
    for (cut in cuts) {
        h.update(sliceBytes(data, prev, cut))
        prev = cut
    }
    h.update(sliceBytes(data, prev, len(data)))
    h.finish()
}

fn streamHmac(algo: string, key: List<byte>, data: List<byte>, cuts: List<int>) -> List<byte> {
    if (algo == "hmac256") {
        let h = HmacSha256(key)
        var prev = 0
        for (cut in cuts) {
            h.update(sliceBytes(data, prev, cut))
            prev = cut
        }
        h.update(sliceBytes(data, prev, len(data)))
        return h.finish()
    }
    if (algo == "hmac384") {
        let h = HmacSha384(key)
        var prev = 0
        for (cut in cuts) {
            h.update(sliceBytes(data, prev, cut))
            prev = cut
        }
        h.update(sliceBytes(data, prev, len(data)))
        return h.finish()
    }
    let h = HmacSha512(key)
    var prev = 0
    for (cut in cuts) {
        h.update(sliceBytes(data, prev, cut))
        prev = cut
    }
    h.update(sliceBytes(data, prev, len(data)))
    h.finish()
}

fn refHkdfExtract(algo: string, salt: List<byte>, ikm: List<byte>) -> List<byte> {
    if (algo == "sha256") {
        return hkdfSha256Extract(salt, ikm)
    }
    hkdfSha512Extract(salt, ikm)
}

fn refHkdfExpand(algo: string, prk: List<byte>, info: List<byte>, n: int) -> List<byte>? {
    if (algo == "sha256") {
        return hkdfSha256Expand(prk, info, n)
    }
    hkdfSha512Expand(prk, info, n)
}

fn refHkdf(algo: string, salt: List<byte>, ikm: List<byte>, info: List<byte>, n: int) -> List<byte>? {
    if (algo == "sha256") {
        return hkdfSha256(salt, ikm, info, n)
    }
    hkdfSha512(salt, ikm, info, n)
}

fn hkdfExpandRaw(algo: string, prk: List<byte>, info: List<byte>, n: int) -> List<byte> {
    match (refHkdfExpand(algo, prk, info, n)) {
        case some(b) -> return b
        case none -> {
            failures = failures + 1
            println("FAIL unexpected none from HKDF expand")
        }
    }
    bytes("")
}

fn checkBytes(label: string, got: List<byte>, want: string) {
    let text = hexEncode(got)
    checks = checks + 1
    println("OUT " + label + " " + text)
    if (text != want) {
        failures = failures + 1
        println("FAIL " + label + " got " + text + " want " + want)
    }
}

fn checkOptBytes(label: string, got: List<byte>?, want: string) {
    match (got) {
        case some(b) -> checkBytes(label, b, want)
        case none -> {
            checks = checks + 1
            failures = failures + 1
            println("FAIL " + label + " got none")
        }
    }
}

fn checkNoneOpt(label: string, got: List<byte>?) {
    checks = checks + 1
    match (got) {
        case some(b) -> {
            failures = failures + 1
            println("FAIL " + label + " expected none got " + str(len(b)) + " bytes")
        }
        case none -> {}
    }
}

fn checkBool(label: string, got: bool, want: bool) {
    checks = checks + 1
    if (got != want) {
        failures = failures + 1
        println("FAIL " + label)
    }
}
'''
        parts: list[list[str]] = []
        current: list[str] = []
        for case in self.cases:
            if current and (len(current) + len(case) > 36):
                parts.append(current)
                current = []
            current.extend(case)
            if len(current) >= 36:
                parts.append(current)
                current = []
        if current:
            parts.append(current)
        part_texts: list[str] = []
        calls: list[str] = []
        for idx, lines in enumerate(parts):
            name = f"part{idx}"
            part_texts.append(f"fn {name}() {{\n" + "\n".join(lines) + "\n}\n")
            calls.append(f"    {name}()")
        main_text = (
            "fn main() {\n"
            + "\n".join(calls)
            + '\n\n    if (failures != 0) {\n'
            + '        println("CRYPTO DIFF FAIL " + str(failures) + " of " + str(checks))\n'
            + "        exit(1)\n"
            + "    }\n"
            + '    println("CRYPTO DIFF OK " + str(checks) + " checks")\n'
            + "}\n"
        )
        return preamble + "\n" + "\n".join(part_texts) + "\n" + main_text


def random_cuts(rng: random.Random, n: int) -> list[int]:
    cuts: list[int] = []
    if n == 0:
        if rng.random() < 0.5:
            cuts.append(0)
        return cuts
    count = rng.randrange(0, min(16, n + 4))
    cuts = [rng.randrange(0, n + 1) for _ in range(count)]
    if rng.random() < 0.25:
        cuts.append(0)
    if rng.random() < 0.25:
        cuts.append(n)
    cuts.sort()
    return cuts


def parse_out(stdout: str, expected: dict[str, str]) -> list[str]:
    errors: list[str] = []
    seen: dict[str, str] = {}
    for raw in stdout.splitlines():
        line = raw.rstrip("\r")
        if line.startswith("OUT "):
            rest = line[4:]
            label, sep, got = rest.partition(" ")
            if not sep:
                errors.append(f"malformed OUT line: {line!r}")
                continue
            if label in seen:
                errors.append(f"duplicate OUT label: {label}")
                continue
            seen[label] = got
        elif line.startswith("FAIL "):
            errors.append(line)
    for label, want in expected.items():
        if label not in seen:
            errors.append(f"missing OUT label: {label}")
            continue
        got = seen[label]
        if got != want:
            errors.append(f"mismatch {label}: got {got} want {want}")
    extra = set(seen) - set(expected)
    if extra:
        errors.append("unexpected OUT labels: " + ", ".join(sorted(extra)[:5]))
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--compiler", default=str(REPO_ROOT / "dist" / "pklc.exe"), help="pklc executable")
    parser.add_argument("--target", default="", help="pklc --target value (default: host)")
    parser.add_argument("--runner", default="", help="command prefix used to execute the built program (e.g. qemu-aarch64)")
    parser.add_argument("--seed", type=int, default=20261223, help="fuzz seed")
    parser.add_argument("--cases", type=int, default=64, help="number of generated fuzz cases")
    parser.add_argument("--long-bytes", type=int, default=2000000, help="multi-megabyte input size; 0 disables")
    parser.add_argument("--emit", default="", help="write the generated PickleScript program and exit")
    parser.add_argument("--build-only", action="store_true", help="build the generated program but do not run it")
    parser.add_argument("--keep", action="store_true", help="keep the temporary work directory")
    args = parser.parse_args()

    check_python_reference()
    program = Program()
    source = program.build(args.cases, args.seed, args.long_bytes)

    if args.emit:
        out_path = Path(args.emit)
        if not out_path.is_absolute():
            out_path = REPO_ROOT / out_path
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(source, encoding="utf-8", newline="\n")
        print(f"wrote {out_path} ({len(source.splitlines())} lines, {len(program.expected)} expected digests)")
        return 0

    workdir = Path(tempfile.mkdtemp(prefix="pkl-crypto-diff-"))
    try:
        src_path = workdir / "crypto_diff_generated.pkl"
        src_path.write_text(source, encoding="utf-8", newline="\n")
        exe_name = "crypto_diff_host.exe" if os.name == "nt" else "crypto_diff_host"
        exe_path = workdir / exe_name
        build_cmd = [args.compiler, "build", str(src_path), "-o", str(exe_path)]
        if args.target:
            build_cmd.extend(["--target", args.target])
        build = subprocess.run(build_cmd, cwd=REPO_ROOT, capture_output=True, text=True)
        if build.returncode != 0:
            sys.stderr.write(build.stdout)
            sys.stderr.write(build.stderr)
            print(f"build failed with exit {build.returncode}", file=sys.stderr)
            return 1
        if args.build_only:
            print(exe_path)
            return 0
        run_cmd = shlex.split(args.runner) + [str(exe_path)] if args.runner else [str(exe_path)]
        run = subprocess.run(run_cmd, cwd=REPO_ROOT, capture_output=True, text=True)
        sys.stdout.write(run.stdout)
        if run.stderr:
            sys.stderr.write(run.stderr)
        if run.returncode != 0:
            print(f"generated program failed with exit {run.returncode}", file=sys.stderr)
            return 1
        if f"CRYPTO DIFF OK " not in run.stdout:
            print("generated program did not report CRYPTO DIFF OK", file=sys.stderr)
            return 1
        errors = parse_out(run.stdout, program.expected)
        if errors:
            for error in errors[:20]:
                print(error, file=sys.stderr)
            print(f"{len(errors)} differential mismatch(es)", file=sys.stderr)
            return 1
        print(f"crypto differential OK: {len(program.expected)} digests verified against Python reference")
        return 0
    finally:
        if args.keep:
            print(f"workdir: {workdir}")
        else:
            shutil.rmtree(workdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
