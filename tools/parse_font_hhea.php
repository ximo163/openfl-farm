<?php
// 一次性/可复用工具（issue #137 implement）：解析 sfnt 字体二进制的
// head/hhea（+OS/2）表，输出 unitsPerEM/ascender/descender 与按 qui 按钮
// 12px 场景换算的首行基线偏移（GUTTER(2)+12×ascentEm vs 原版 Verdana 公式
// 值 14.0703125——换算链出处见 src/shim/DeviceFontMetrics.hx 类头注）。
//
// 为什么存在：#137 的归因需要「DeviceFonts 实际注册的 CJK 字体二进制实测
// ascent/descent」对比 Flash 设备字度量——容器里没有 Android 系统字体，
// NotoSansSC 需自行下载到独立目录后传入路径（未信文件按容器规矩不进仓、
// 脚本不在其目录内运行）。纯表目录 + 定长结构读取，无第三方依赖；TTC
// 容器（ttcf 魔数）取第一个 face。
//
// 实证基线（2026-12-03，google/fonts 仓 NotoSansSC[wght].ttf）：
//   upem=1000 hheaAscender=1160 hheaDescender=-288 → ascentEm=1.16、
//   12px 基线 15.92 vs 原版 14.0703125 → 低 1.8497px（issue 首选假设的
//   逐位证实；对照 DejaVuSans ascentEm=0.928 说明 1.16 是 CJK 字面特征
//   不是字体普遍值）。
//
// 用法：php tools/parse_font_hhea.php <字体文件路径>
$path = $argv[1];
$data = file_get_contents($path);
if ($data === false) { fwrite(STDERR, "cannot read $path\n"); exit(2); }
if (substr($data, 0, 4) === 'ttcf') {
    $faceOffset = unpack('N', substr($data, 12, 4))[1];
} else {
    $faceOffset = 0;
}
$numTables = unpack('n', substr($data, $faceOffset + 4, 2))[1];
$tables = [];
for ($i = 0; $i < $numTables; $i++) {
    $rec = substr($data, $faceOffset + 12 + $i * 16, 16);
    $tag = substr($rec, 0, 4);
    $off = unpack('N', substr($rec, 8, 4))[1];
    $len = unpack('N', substr($rec, 12, 4))[1];
    $tables[$tag] = [$off, $len];
}
foreach (['head', 'hhea'] as $need) {
    if (!isset($tables[$need])) { fwrite(STDERR, "missing $need table\n"); exit(2); }
}
[$ho] = $tables['head'];
$upem = unpack('n', substr($data, $ho + 18, 2))[1];
[$hh] = $tables['hhea'];
$asc = unpack('n', substr($data, $hh + 4, 2))[1];
if ($asc >= 0x8000) $asc -= 0x10000; // int16
$desc = unpack('n', substr($data, $hh + 6, 2))[1];
if ($desc >= 0x8000) $desc -= 0x10000;
$gap = unpack('n', substr($data, $hh + 8, 2))[1];
if ($gap >= 0x8000) $gap -= 0x10000;
$os2 = null;
if (isset($tables['OS/2'])) {
    [$oo] = $tables['OS/2'];
    $sAsc = unpack('n', substr($data, $oo + 68, 2))[1]; if ($sAsc >= 0x8000) $sAsc -= 0x10000;
    $sDesc = unpack('n', substr($data, $oo + 70, 2))[1]; if ($sDesc >= 0x8000) $sDesc -= 0x10000;
    $os2 = "OS/2 typoAscent=$sAsc typoDescent=$sDesc";
}
printf("file=%s upem=%d hheaAscender=%d hheaDescender=%d lineGap=%d %s\n", basename($path), $upem, $asc, $desc, $gap, $os2 ?? '');
printf("ascentEm=%.10g descentEm=%.10g\n", $asc / $upem, -$desc / $upem);
printf("baseline12px=%.6f flashTarget=14.070312 shift=%.6f\n", 2 + 12 * $asc / $upem, (2 + 12 * $asc / $upem) - 14.0703125);
