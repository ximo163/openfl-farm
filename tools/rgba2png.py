#!/usr/bin/env python3
# rgba2png —— 视觉门截图 dump（原始 RGBA 字节流）转 PNG 的零依赖小工具。
# 视觉探针/SCENARIO_DUMP_SHOTS 落的是无头的 RGBA 流（readPixelsStraight 直出，
# 行主序、每像素 4 字节 R,G,B,A），容器里没有 PIL/ImageMagick 不能现成转码，
# 这里按 PNG spec 直接写：IHDR + zlib 压缩的 filter-0 扫描行 + IEND。
#
# 用法：python3 tools/rgba2png.py <in.rgba> <out.png> <width> <height>
# 宽/高由 dump 方的 meta（如 drive-bagbadge 的 bagbadge.meta.json cropBox）给出，
# 数据流本身无头、不自带尺寸。

import struct
import sys
import zlib


def png_chunk(tag: bytes, payload: bytes) -> bytes:
    return (struct.pack(">I", len(payload)) + tag + payload
            + struct.pack(">I", zlib.crc32(tag + payload) & 0xFFFFFFFF))


def main() -> int:
    if len(sys.argv) != 5:
        sys.stderr.write("usage: rgba2png.py <in.rgba> <out.png> <width> <height>\n")
        return 2
    src, dst, w, h = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
    data = open(src, "rb").read()
    if len(data) != w * h * 4:
        sys.stderr.write(f"rgba2png: {src} 长度 {len(data)} != {w}*{h}*4={w * h * 4}\n")
        return 1
    rows = []
    stride = w * 4
    for y in range(h):
        rows.append(b"\x00" + data[y * stride:(y + 1) * stride])  # filter 0
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)  # 8bit RGBA
    png = (b"\x89PNG\r\n\x1a\n"
           + png_chunk(b"IHDR", ihdr)
           + png_chunk(b"IDAT", zlib.compress(b"".join(rows), 9))
           + png_chunk(b"IEND", b""))
    open(dst, "wb").write(png)
    print(f"rgba2png: {src} → {dst}（{w}×{h}，{len(png)} 字节）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
