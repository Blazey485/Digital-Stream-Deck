#!/usr/bin/env python3
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
"""Encrypt one short string with the server's RSA public key (OAEP-SHA256).

Input (stdin, JSON): {"n": "<hex modulus>", "e": "<hex exponent>", "text": "..."}
Output (stdout): base64 ciphertext, and nothing else.

Only the Python standard library and /usr/bin/openssl are used. The plaintext
and the private details never appear in argv; the public key lives in a private
temporary directory that is removed before this program exits.
"""

import base64
import json
import os
import subprocess
import sys
import tempfile

OPENSSL = "/usr/bin/openssl"


def der_length(length):
    if length < 0x80:
        return bytes([length])
    raw = length.to_bytes((length.bit_length() + 7) // 8, "big")
    return bytes([0x80 | len(raw)]) + raw


def der(tag, value):
    return bytes([tag]) + der_length(len(value)) + value


def der_integer(number):
    if number < 0:
        raise ValueError("negative RSA number")
    raw = number.to_bytes(max(1, (number.bit_length() + 7) // 8), "big")
    # DER integers are signed: keep a leading zero when the high bit is set.
    if raw[0] & 0x80:
        raw = b"\x00" + raw
    return der(0x02, raw)


def spki_pem(n_hex, e_hex):
    modulus = int(n_hex, 16)
    exponent = int(e_hex, 16)
    if modulus <= 0 or exponent <= 0:
        raise ValueError("invalid RSA public key")

    rsa_key = der(0x30, der_integer(modulus) + der_integer(exponent))
    # rsaEncryption: 1.2.840.113549.1.1.1, with NULL parameters.
    algorithm = der(
        0x30,
        der(0x06, bytes.fromhex("2a864886f70d010101")) + der(0x05, b""),
    )
    subject_public_key_info = der(
        0x30, algorithm + der(0x03, b"\x00" + rsa_key)
    )
    encoded = base64.b64encode(subject_public_key_info).decode("ascii")
    lines = [encoded[i:i + 64] for i in range(0, len(encoded), 64)]
    return "-----BEGIN PUBLIC KEY-----\n" + "\n".join(lines) + "\n-----END PUBLIC KEY-----\n"


def fail(message):
    print(message, file=sys.stderr)
    return 1


def main():
    try:
        request = json.loads(sys.stdin.buffer.read().decode("utf-8"))
    except (ValueError, UnicodeError):
        return fail("Invalid JSON input.")

    if not isinstance(request, dict):
        return fail("Invalid JSON input.")
    n_hex = request.get("n")
    e_hex = request.get("e")
    text = request.get("text")
    if not isinstance(n_hex, str) or not isinstance(e_hex, str) or not isinstance(text, str):
        return fail("Missing n, e, or text.")
    try:
        public_key = spki_pem(n_hex, e_hex)
    except (ValueError, TypeError):
        return fail("Invalid RSA public key.")

    plaintext = text.encode("utf-8")
    if not plaintext:
        return fail("Empty plaintext.")

    try:
        with tempfile.TemporaryDirectory(prefix="macside-auth-") as directory:
            os.chmod(directory, 0o700)
            pem_path = os.path.join(directory, "public.pem")
            with open(pem_path, "w", encoding="ascii") as handle:
                os.chmod(pem_path, 0o600)
                handle.write(public_key)
            result = subprocess.run(
                [
                    OPENSSL, "pkeyutl", "-encrypt", "-pubin",
                    "-inkey", pem_path,
                    "-pkeyopt", "rsa_padding_mode:oaep",
                    "-pkeyopt", "rsa_oaep_md:sha256",
                    "-pkeyopt", "rsa_mgf1_md:sha256",
                ],
                input=plaintext,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                timeout=10,
            )
    except (OSError, subprocess.SubprocessError):
        return fail("Encryption failed.")

    if result.returncode != 0 or not result.stdout:
        return fail("Encryption failed.")
    sys.stdout.write(base64.b64encode(result.stdout).decode("ascii") + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
