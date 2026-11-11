# -*- coding: utf-8 -*-
# ГИЛЬД-БОСС: фон арены (860x600), знамёна-фланги (2), рамка HP (9-патч).
# Гамма гильдии: фиолет + золото. PIL, CC0.
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = r'E:\StalkerRevert\StalkerRevert\inbox\guild_boss_art'
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(31)
PUR = (90, 60, 130)
PUR_D = (24, 16, 36)
GOLD = (232, 178, 58)


def glow(d, cx, cy, rx, ry, color, alpha, steps=12):
    for i in range(steps, 0, -1):
        k = i / steps
        a = int(alpha * (1 - k) ** 1.5)
        d.ellipse([cx - rx * k, cy - ry * k, cx + rx * k, cy + ry * k], fill=color + (a,))


# ==================== ФОН АРЕНЫ 860x600 ====================
W, H = 860, 600
img = Image.new('RGB', (W, H))
px = img.load()
top, bot = (16, 10, 26), (36, 22, 52)
for y in range(H):
    t = y / (H - 1)
    r = top[0] + (bot[0] - top[0]) * t
    g = top[1] + (bot[1] - top[1]) * t
    b = top[2] + (bot[2] - top[2]) * t
    n = rng.normal(0, 2.0)
    for x in range(W):
        px[x, y] = (max(0, min(255, int(r + n))), max(0, min(255, int(g + n))),
                    max(0, min(255, int(b + n))))
img = img.convert('RGBA')
# каменные плиты пола (арена) — перспективные трапеции слабо
floor = Image.new('RGBA', (W, H), (0, 0, 0, 0))
fd = ImageDraw.Draw(floor)
for i in range(6):
    y0 = H * 0.55 + i * 42
    fd.line([(0, y0), (W, y0)], fill=(150, 120, 180, 26), width=2)
for k in range(-4, 9):
    x0 = W // 2 + k * 110
    fd.line([(x0, H * 0.55), (W // 2 + k * 150, H)], fill=(150, 120, 180, 22), width=2)
img.alpha_composite(floor)
# руины по верхним углам
ruins = Image.new('RGBA', (W, H), (0, 0, 0, 0))
rd = ImageDraw.Draw(ruins)
for (bx, by, bw, bh) in [(20, 60, 60, 130), (60, 100, 34, 90), (120, 70, 26, 120),
                         (W - 90, 55, 55, 140), (W - 140, 110, 30, 85)]:
    rd.rectangle([bx, by, bx + bw, by + bh], fill=(*PUR_D, 220), outline=(90, 70, 120, 160))
    rd.rectangle([bx - 6, by + bh - 8, bx + bw + 6, by + bh], fill=(*PUR_D, 235))
ruins = ruins.filter(ImageFilter.GaussianBlur(1))
img.alpha_composite(ruins)
# центральное пятно света (под портрет босса)
spot = Image.new('RGBA', (W, H), (0, 0, 0, 0))
sd = ImageDraw.Draw(spot)
glow(sd, W // 2, H * 0.42, 330, 200, (170, 120, 220), 70, steps=14)
spot = spot.filter(ImageFilter.GaussianBlur(50))
img.alpha_composite(spot)
# туман снизу
fog = Image.new('RGBA', (W, H), (0, 0, 0, 0))
fg = ImageDraw.Draw(fog)
for i in range(4):
    y = int(H * (0.72 + 0.07 * i))
    fg.ellipse([-100, y, W + 100, y + 70], fill=(140, 110, 170, 30))
fog = fog.filter(ImageFilter.GaussianBlur(36))
img.alpha_composite(fog)
# виньетка
vig = Image.new('L', (W, H), 0)
dv = ImageDraw.Draw(vig)
dv.rectangle([0, 0, W, H], fill=105)
dv.ellipse([-W * 0.3, -H * 0.3, W * 1.3, H * 1.3], fill=0)
vig = vig.filter(ImageFilter.GaussianBlur(56))
dark = Image.new('RGBA', (W, H), (0, 0, 0, 255))
dark.putalpha(vig)
img.alpha_composite(dark)
img.convert('RGB').save(os.path.join(OUT, 'boss_arena_bg.png'))
print('ARENA OK')


# ==================== ЗНАМЁНА-ФЛАНГИ 90x220 ====================
def banner(mirror):
    bw, bh = 90, 220
    b = Image.new('RGBA', (bw, bh), (0, 0, 0, 0))
    d = ImageDraw.Draw(b)
    # полотно с рваным низом
    pts = [(10, 0), (bw - 10, 0), (bw - 10, bh - 60)]
    x = bw - 10
    r2 = np.random.default_rng(77 if not mirror else 78)
    while x > 10:
        nx = x - int(r2.integers(10, 22))
        ny = bh - 60 + int(r2.integers(0, 40))
        pts.append((x, ny))
        pts.append((nx, ny))
        x = nx
    pts += [(10, bh - 60)]
    d.polygon([(10, 0), (bw - 10, 0), (bw - 10, bh - 60)] + pts[2:], fill=(44, 28, 62, 245),
              outline=(120, 90, 160, 255))
    # поперечные полосы выцветания
    for i in range(3):
        d.line([(14, 40 + i * 36), (bw - 14, 40 + i * 36)], fill=(70, 50, 100, 120), width=3)
    # эмблема: коготь/череп гильдии — медальон
    d.ellipse([bw // 2 - 22, 34, bw // 2 + 22, 78], outline=GOLD + (255,), width=3)
    d.ellipse([bw // 2 - 12, 44, bw // 2 + 12, 68], fill=(20, 14, 30, 255))
    # глаз-медальон
    d.ellipse([bw // 2 - 6, 50, bw // 2 + 6, 62], fill=(190, 140, 255, 255))
    # подвес сверху
    d.rectangle([bw // 2 - 3, 0, bw // 2 + 3, 10], fill=GOLD + (255,))
    if mirror:
        b = b.transpose(Image.FLIP_LEFT_RIGHT)
    return b


banner(False).save(os.path.join(OUT, 'banner_guild_left.png'))
banner(True).save(os.path.join(OUT, 'banner_guild_right.png'))
print('BANNERS OK')


# ==================== РАМКА HP 160x28 (9-патч) ====================
fw, fh = 160, 28
f = Image.new('RGBA', (fw, fh), (0, 0, 0, 0))
d = ImageDraw.Draw(f)
d.rounded_rectangle([2, 2, fw - 2, fh - 2], radius=6, fill=(14, 10, 20, 235),
                    outline=(120, 90, 160, 255), width=3)
d.rounded_rectangle([4, 4, fw - 4, fh - 4], radius=4, outline=GOLD + (220,), width=1)
f.save(os.path.join(OUT, 'hp_frame.png'))
print('HP FRAME OK')
