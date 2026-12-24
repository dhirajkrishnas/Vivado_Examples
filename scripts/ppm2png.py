"""Maintainer tool: turns the .ppm pictures that testbenches save into .png files.

python scripts/ppm2png.py picture.ppm picture.png [scale]
"""
import struct
import sys
import zlib


def main(source, target, scale=1):
    numbers = open(source).read().split()
    assert numbers[0] == "P3"
    width, height, top = map(int, numbers[1:4])
    values = bytes(int(n) * 255 // top for n in numbers[4:4 + width * height * 3])
    rows = b""
    for y in range(height):
        row = values[y * width * 3:(y + 1) * width * 3]
        wide = b"".join(row[i:i + 3] * scale for i in range(0, len(row), 3))
        rows += (b"\0" + wide) * scale

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    with open(target, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(chunk(b"IHDR", struct.pack(">IIBBBBB", width * scale, height * scale, 8, 2, 0, 0, 0)))
        f.write(chunk(b"IDAT", zlib.compress(rows, 9)))
        f.write(chunk(b"IEND", b""))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 1)
