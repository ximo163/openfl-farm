#!/usr/bin/env python3
"""修好 assets/legacy/ 里几个 Flash 能放、swf 转换器读不了的装饰素材（#459 查出的三件）。

只改构建用的副本，不碰 legacy/deploy/ 的原件；画面数据一个字节不变。由 sync-legacy-assets.sh 在拷贝后调用。
- diy/62（鼎园别墅）、diy/64（炫彩狗窝）：JPEG 的表和图像之间多了一对结束、开始标记（FFD9 FFD8），
  转换器读到第一个结束标记就停，以为没有图。去掉这四个字节。
- diy/265（碧海风情）：压缩数据完整（解出的长度与文件头一致），只有末尾的校验值不对。重新压缩。
用法：repair-swf.py assets/legacy/<清单路径>
"""
import os
import struct
import sys
import zlib


def unpack(raw):
    if raw[:3] != b"CWS":
        raise ValueError("不是压缩的 swf")
    body = zlib.decompressobj().decompress(raw[8:-4])   # 不含末尾 4 字节校验值
    if len(body) + 8 != struct.unpack_from("<I", raw, 4)[0]:
        raise ValueError("解出的长度与文件头不一致，不是只坏了校验值")
    return body


def join_jpeg(jpeg):
    """去掉图像数据之前的 FFD9 FFD8；没有就原样返回。"""
    i = 0
    while i + 4 <= len(jpeg) and jpeg[i] == 0xFF and jpeg[i + 1] != 0xDA:
        if jpeg[i:i + 4] == b"\xff\xd9\xff\xd8":
            return jpeg[:i] + jpeg[i + 4:]
        i += 2 if jpeg[i + 1] == 0xD8 else 2 + struct.unpack_from(">H", jpeg, i + 2)[0]
    return jpeg


def repair(raw):
    body = unpack(raw)
    pos = ((5 + 4 * (body[0] >> 3)) + 7) // 8 + 4   # 画面尺寸、帧率、帧数
    out = [body[:pos]]
    while pos + 2 <= len(body):
        start = pos
        head, = struct.unpack_from("<H", body, pos)
        size = head & 63
        pos += 2
        if size == 63:
            size, = struct.unpack_from("<I", body, pos)
            pos += 4
        tag, data = body[start:pos + size], body[pos:pos + size]
        pos += size
        if head >> 6 == 35:   # DefineBitsJPEG3：编号 2 字节、JPEG 长度 4 字节、JPEG、透明度
            length, = struct.unpack_from("<I", data, 2)
            jpeg = join_jpeg(data[6:6 + length])
            if len(jpeg) != length:
                data = data[:2] + struct.pack("<I", len(jpeg)) + jpeg + data[6 + length:]
                tag = struct.pack("<HI", 35 << 6 | 63, len(data)) + data
        out.append(tag)
    body = b"".join(out)
    return b"CWS" + raw[3:4] + struct.pack("<I", len(body) + 8) + zlib.compress(body, 9)


path = sys.argv[1]
with open(path, "rb") as f:
    fixed = repair(f.read())
stat = os.stat(path)
with open(path, "wb") as f:
    f.write(fixed)
os.utime(path, (stat.st_atime, stat.st_mtime))   # 转换缓存按修改时间判断新旧，保持不变
