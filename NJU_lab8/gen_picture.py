#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
生成实验8的 VGA 图片资源（12bit RGB444，按列排列）：
  resource/picture.hex  背景图 640x512（第480行以下填白）
  resource/ball.hex     小球 64x64 的 sprite（RGB444，000 视为透明）
地址排列：addr = h * 512 + v，与 top.v 里 {h_addr, v_addr[8:0]} 一致。
"""
import math
import os

ROOT = os.path.dirname(os.path.abspath(__file__))
RES = os.path.join(ROOT, "resource")
os.makedirs(RES, exist_ok=True)


def rgb(r, g, b):
    """0~15 的 RGB444 -> 3位hex字符串"""
    return "%03X" % ((r << 8) | (g << 4) | b)


# ---------- 背景图 640x512 ----------
# 设计：横向 8 色彩虹竖条 + 中心白色圆环 + 四角色块，方便验证三通道与坐标
RAINBOW = [
    (15, 0, 0), (15, 8, 0), (15, 15, 0), (0, 15, 0),
    (0, 15, 15), (0, 0, 15), (8, 0, 15), (15, 0, 15),
]

lines = []
for h in range(640):
    for v in range(512):
        if v >= 480:
            # 消隐区，填白（讲义要求）
            lines.append(rgb(15, 15, 15))
            continue
        r, g, b = RAINBOW[(h * 8) // 640]
        # 中心圆环（圆心 320,240，半径 150~170）画白
        d = math.hypot(h - 320, v - 240)
        if 150 <= d <= 170:
            r = g = b = 15
        # 中心实心圆内画反色，增加对比
        if d < 60:
            r, g, b = (15 - r), (15 - g), (15 - b)
        lines.append(rgb(r, g, b))

with open(os.path.join(RES, "picture.hex"), "w", encoding="ascii") as f:
    f.write("\n".join(lines) + "\n")
print("picture.hex: %d words" % len(lines))

# ---------- 小球 64x64 ----------
# 红色球 + 白色高光点，背景 000（在 top.v 里当透明处理）
blines = []
for v in range(64):
    for h in range(64):
        d = math.hypot(h - 32, v - 32)
        if d <= 30:
            # 球面：红色渐变
            shade = 15 - int(d / 8)
            shade = max(6, shade)
            r, g, b = shade, int(shade * 0.25), int(shade * 0.25)
            # 左上高光
            if math.hypot(h - 22, v - 22) < 7:
                r = g = b = 15
        else:
            r = g = b = 0
        blines.append(rgb(r, g, b))

with open(os.path.join(RES, "ball.hex"), "w", encoding="ascii") as f:
    f.write("\n".join(blines) + "\n")
print("ball.hex: %d words" % len(blines))
