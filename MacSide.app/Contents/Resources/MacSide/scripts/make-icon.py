#!/usr/bin/env python3
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
"""Pad the MacSide logo to a square PNG for macOS icon generation.

Uses only the Python standard library so the app build needs no third-party
packages. The source logo is RGBA; other common 8-bit PNG color types are also
accepted and converted to RGBA.
"""

import struct
import sys
import zlib


PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
BYTES_PER_PIXEL = {0: 1, 2: 3, 4: 2, 6: 4}


def read_png(path):
    with open(path, "rb") as handle:
        data = handle.read()
    if not data.startswith(PNG_SIGNATURE):
        raise ValueError("not a PNG file")

    position = len(PNG_SIGNATURE)
    width = height = depth = color_type = interlace = None
    compressed = []
    while position + 12 <= len(data):
        length = struct.unpack(">I", data[position:position + 4])[0]
        chunk_type = data[position + 4:position + 8]
        chunk = data[position + 8:position + 8 + length]
        position += 12 + length
        if chunk_type == b"IHDR":
            width, height, depth, color_type, _, _, interlace = struct.unpack(
                ">IIBBBBB", chunk
            )
        elif chunk_type == b"IDAT":
            compressed.append(chunk)
        elif chunk_type == b"IEND":
            break

    if depth != 8 or color_type not in BYTES_PER_PIXEL or interlace != 0:
        raise ValueError("unsupported PNG format; expected 8-bit non-interlaced")
    if not width or not height:
        raise ValueError("PNG has no dimensions")

    raw = zlib.decompress(b"".join(compressed))
    pixel_size = BYTES_PER_PIXEL[color_type]
    stride = width * pixel_size
    rows = []
    previous = bytearray(stride)
    offset = 0
    for _ in range(height):
        filter_type = raw[offset]
        offset += 1
        row = bytearray(raw[offset:offset + stride])
        offset += stride
        for index in range(stride):
            left = row[index - pixel_size] if index >= pixel_size else 0
            above = previous[index]
            upper_left = previous[index - pixel_size] if index >= pixel_size else 0
            if filter_type == 1:
                predictor = left
            elif filter_type == 2:
                predictor = above
            elif filter_type == 3:
                predictor = (left + above) // 2
            elif filter_type == 4:
                estimate = left + above - upper_left
                distances = (
                    abs(estimate - left),
                    abs(estimate - above),
                    abs(estimate - upper_left),
                )
                if distances[0] <= distances[1] and distances[0] <= distances[2]:
                    predictor = left
                elif distances[1] <= distances[2]:
                    predictor = above
                else:
                    predictor = upper_left
            elif filter_type == 0:
                predictor = 0
            else:
                raise ValueError("unknown PNG filter %d" % filter_type)
            row[index] = (row[index] + predictor) & 0xFF
        rows.append(row)
        previous = row

    rgba = bytearray(width * height * 4)
    for y, row in enumerate(rows):
        for x in range(width):
            source = x * pixel_size
            target = (y * width + x) * 4
            if color_type == 6:
                rgba[target:target + 4] = row[source:source + 4]
            elif color_type == 2:
                rgba[target:target + 3] = row[source:source + 3]
                rgba[target + 3] = 0xFF
            elif color_type == 4:
                rgba[target] = rgba[target + 1] = rgba[target + 2] = row[source]
                rgba[target + 3] = row[source + 1]
            else:
                rgba[target] = rgba[target + 1] = rgba[target + 2] = row[source]
                rgba[target + 3] = 0xFF
    return width, height, rgba


def write_png(path, width, height, rgba):
    rows = []
    for y in range(height):
        start = y * width * 4
        rows.append(b"\x00" + bytes(rgba[start:start + width * 4]))
    raw = b"".join(rows)

    def chunk(chunk_type, payload):
        body = chunk_type + payload
        return (
            struct.pack(">I", len(payload))
            + body
            + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)
        )

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    output = (
        PNG_SIGNATURE
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )
    with open(path, "wb") as handle:
        handle.write(output)


def square_rgba(width, height, rgba):
    size = max(width, height)
    canvas = bytearray(size * size * 4)
    offset_x = (size - width) // 2
    offset_y = (size - height) // 2
    for y in range(height):
        source = y * width * 4
        target = ((y + offset_y) * size + offset_x) * 4
        canvas[target:target + width * 4] = rgba[source:source + width * 4]
    return size, canvas


def main(argv):
    if len(argv) != 3:
        print("usage: make-icon.py SOURCE.png OUTPUT.png", file=sys.stderr)
        return 2
    try:
        width, height, rgba = read_png(argv[1])
        size, padded = square_rgba(width, height, rgba)
        write_png(argv[2], size, size, padded)
    except Exception as error:
        print("make-icon.py: %s" % error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
