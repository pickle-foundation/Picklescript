#!/usr/bin/env python3
"""Sign package manifests and registry metadata with an Ed25519 key.

Signing stays in release tooling; verification lives in `std.crypto` and
`pklc verify`. This helper uses OpenSSL for the private-key operation and
writes the same formats the client verifies:

  sign_package.py manifest --dir <pkgdir> --name <vendor/pkg> --version <v>
      --module <module> --key <private.pem>

      Writes `pickle-manifest.json` (sorted file paths with `sha256=` hashes)
      and the raw 64-byte `pickle-manifest.sig` beside it.

  sign_package.py response --body <response.json> --key <private.pem>
      [--out <signature.bin>]

      Signs the exact response body bytes. Prints `key_id=<16 hex>` and
      `signature=<128 hex>` for the `X-Pickle-Key-Id` and
      `X-Pickle-Signature` response headers.

  sign_package.py manifest-signature --body <manifest.json> --key <private.pem>

      Prints `key_id=<16 hex>` and `signature=<128 hex>` for a per-version
      `manifest`/`signature`/`key_id` object in a registry versions response.

The public key id is the first 16 hex characters of SHA-256 over the raw
32-byte public key.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import sys
import tempfile
from pathlib import Path

SPKI_PREFIX = bytes.fromhex("302a300506032b6570032100")


def openssl(args: list[str], data: bytes | None = None) -> bytes:
    result = subprocess.run(["openssl", *args], input=data, capture_output=True)
    if result.returncode != 0:
        sys.stderr.write(result.stderr.decode(errors="replace"))
        raise SystemExit(1)
    return result.stdout


def key_info(key_path: Path) -> tuple[bytes, str]:
    der = openssl(["pkey", "-in", str(key_path), "-pubout", "-outform", "DER"])
    if len(der) != 44 or not der.startswith(SPKI_PREFIX):
        raise SystemExit("key is not an Ed25519 key")
    raw = der[12:]
    key_id = hashlib.sha256(raw).hexdigest()[:16]
    return raw, key_id


def sign_bytes(key_path: Path, data: bytes) -> bytes:
    with tempfile.TemporaryDirectory(prefix="pkl-sign-") as tmp:
        tmp_path = Path(tmp)
        src = tmp_path / "in.bin"
        dst = tmp_path / "out.sig"
        src.write_bytes(data)
        openssl(["pkeyutl", "-sign", "-inkey", str(key_path), "-rawin", "-in", str(src), "-out", str(dst)])
        return dst.read_bytes()


def package_files(root: Path) -> list[Path]:
    files: list[Path] = []
    for path in root.rglob("*"):
        if not path.is_file():
            continue
        rel = path.relative_to(root).as_posix()
        if rel in ("pickle-manifest.json", "pickle-manifest.sig", ".pickle-ok"):
            continue
        files.append(path)
    return sorted(files, key=lambda p: p.relative_to(root).as_posix())


def cmd_manifest(args: argparse.Namespace) -> int:
    root = Path(args.dir).resolve()
    if not root.is_dir():
        raise SystemExit(f"not a directory: {root}")
    files: dict[str, str] = {}
    for path in package_files(root):
        rel = path.relative_to(root).as_posix()
        files[rel] = "sha256=" + hashlib.sha256(path.read_bytes()).hexdigest()
    manifest = {
        "name": args.name,
        "version": args.version,
        "module": args.module,
        "files": files,
    }
    text = json.dumps(manifest, sort_keys=True, separators=(",", ":"))
    manifest_path = root / "pickle-manifest.json"
    sig_path = root / "pickle-manifest.sig"
    manifest_path.write_text(text, encoding="utf-8", newline="\n")
    sig = sign_bytes(Path(args.key), text.encode("utf-8"))
    sig_path.write_bytes(sig)
    _, key_id = key_info(Path(args.key))
    print(f"wrote {manifest_path} ({len(files)} files) and {sig_path}")
    print(f"key_id={key_id}")
    return 0


def cmd_response(args: argparse.Namespace) -> int:
    data = Path(args.body).read_bytes()
    sig = sign_bytes(Path(args.key), data)
    _, key_id = key_info(Path(args.key))
    if args.out:
        Path(args.out).write_bytes(sig)
    print(f"key_id={key_id}")
    print(f"signature={sig.hex()}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_manifest = sub.add_parser("manifest", help="write a signed package manifest")
    p_manifest.add_argument("--dir", required=True)
    p_manifest.add_argument("--name", required=True)
    p_manifest.add_argument("--version", required=True)
    p_manifest.add_argument("--module", required=True)
    p_manifest.add_argument("--key", required=True)
    p_manifest.set_defaults(func=cmd_manifest)

    p_response = sub.add_parser("response", help="sign registry response bytes")
    p_response.add_argument("--body", required=True)
    p_response.add_argument("--key", required=True)
    p_response.add_argument("--out", default="")
    p_response.set_defaults(func=cmd_response)

    p_manifest_sig = sub.add_parser("manifest-signature", help="sign a per-version manifest string")
    p_manifest_sig.add_argument("--body", required=True)
    p_manifest_sig.add_argument("--key", required=True)
    p_manifest_sig.set_defaults(func=cmd_response)

    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
