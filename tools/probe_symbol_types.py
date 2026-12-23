# -*- coding: utf-8 -*-
"""符号形态探针（issue #305）：列出给定 swf 的 SymbolClass 导出符号的
定义 tag 类型（DefineSprite/DefineButton2/DefineBits*），决定符号 shim
的基类（MovieClip+bind / SimpleButton+bindButton / BitmapData+bindBitmap）。
tools/gen_pasture_symbol_shims.py 按模块导入本文件（load_exports）——非
一次性脚本，改导出契约须同步生成器。不改动 dump_swf.php 的输出契约
（共享工具，改输出格式会破坏既有解析器）。
用法：python3 tools/probe_symbol_types.py <file.swf> [...]（仓库根）
"""
import sys
import zlib

TAG_BUTTON = {7, 34}          # DefineButton / DefineButton2
TAG_BITMAP = {6, 20, 21, 35, 36}  # DefineBits/Lossless/JPEG2/JPEG3/Lossless2
TAG_SPRITE = 39               # DefineSprite
# 各 Define* tag 的 char id 都是记录体首 u16（RECT 开头的 shape 类也一样——
# 这里只读首 u16，不消费体）
RECT_TAGS = {2, 22, 32, 83}   # DefineShape 族（RECT 前置，但首 u16 仍是 id）


def u16(d, p):
    return (d[p] | (d[p + 1] << 8))


def skip_rect(d, p):
    """RECT：5 bit nbits + 4×nbits 有符号位。返回 RECT 之后的字节位。"""
    first = d[p]
    nbits = first >> 3
    total_bits = 5 + 4 * nbits
    return p + (total_bits + 7) // 8


def walk(d):
    """顶层 tag 流 → (charId→tagCode, exports{name→charId})。
    头部：8 字节文件头（签名+版本+全长）+ RECT + u16 帧率 + u16 帧数，
    之后才是 tag 流（SWF 规格「The SWF header」节）。"""
    kinds = {}
    exports = {}
    p = skip_rect(d, 8) + 4
    while p + 2 <= len(d):
        code_len = u16(d, p)
        code = code_len >> 6
        tlen = code_len & 0x3F
        p += 2
        if tlen == 0x3F:
            tlen = int.from_bytes(d[p:p + 4], "little")
            p += 4
        body = d[p:p + tlen]
        if code in (39,) or code in TAG_BUTTON or code in TAG_BITMAP or code in RECT_TAGS \
                or code in (14, 10, 48, 49, 37, 46, 75):
            if len(body) >= 2:
                kinds[u16(body, 0)] = code
        if code == 76:  # SymbolClass
            q = 0
            count = int.from_bytes(body[q:q + 2], "little")
            q += 2
            for _ in range(count):
                cid = int.from_bytes(body[q:q + 2], "little")
                q += 2
                end = body.index(b"\x00", q)
                name = body[q:end].decode("utf-8", "replace")
                exports[name] = cid
                q = end + 1
        if code == 0:
            break
        p += tlen
    return kinds, exports


def main():
    for path in sys.argv[1:]:
        raw = open(path, "rb").read()
        if raw[:1] == b"C":  # CWS：zlib 压缩体
            d = raw[:8] + zlib.decompress(raw[8:])
        else:
            d = raw
        kinds, exports = walk(d)
        print("== " + path)
        for name, cid in sorted(exports.items(), key=lambda kv: kv[1]):
            code = kinds.get(cid)
            if code == TAG_SPRITE:
                kind = "sprite"
            elif code in TAG_BUTTON:
                kind = "button"
            elif code in TAG_BITMAP:
                kind = "bitmap"
            elif code is None:
                kind = "char%d-no-def?" % cid
            else:
                kind = "tag%d" % code
            print("    %-24s char#%-4d %s" % (name, cid, kind))


if __name__ == "__main__":
    main()
