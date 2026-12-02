#!/usr/bin/env python3
"""Draw the 1024pt app icon: an ink field with a cream cross."""
import struct
import zlib
from pathlib import Path

SIZE = 1024
BG = (0x17, 0x15, 0x10)
INK = (0xED, 0xE4, 0xD3)
GOLD = (0xC3, 0x9B, 0x5A)


def blend(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def shade(x, y):
    # Soft vertical gradient so the icon reads at small sizes.
    t = y / (SIZE - 1)
    colour = blend((0x1C, 0x1A, 0x15), (0x11, 0x10, 0x0C), t)

    # Upright of the cross.
    if 490 <= x <= 534 and 232 <= y <= 792:
        return INK
    # Crossbar, set at the golden section.
    if 306 <= x <= 718 and 372 <= y <= 416:
        return INK
    return colour


rows = bytearray()
for y in range(SIZE):
    rows.append(0)
    for x in range(SIZE):
        rows.extend(shade(x, y))


def chunk(tag, data):
    body = tag + data
    return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)


png = b"\x89PNG\r\n\x1a\n"
png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
png += chunk(b"IDAT", zlib.compress(bytes(rows), 9))
png += chunk(b"IEND", b"")

target = Path(__file__).resolve().parent.parent / "CatholicDaily/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
target.write_bytes(png)
print(f"wrote {target} ({len(png) / 1024:.0f} KB)")
