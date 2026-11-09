# -*- coding: utf-8 -*-
# ПАК ИВЕНТОВЫХ МИНИ-ИГР (bolts/chain/labyrinth/vault — ноль ассетов):
# фон поля 640x640, рамка-оверлей, шапка-баннер, рамка попапов, стрелки.
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = r'E:\StalkerRevert\StalkerRevert\inbox\event_games_art'
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(414)
HAZARD = (224, 108, 40)
GOLD = (232, 178, 58)
SWAMP = (44, 74, 36)


def vgrad(w, h, top, bot, noise_amp=2.0, seed=1):
    img = Image.new('RGB', (w, h))
    px = img.load()
    n = np.random.default_rng(seed).normal(0, noise_amp, (h, w, 1))
    for y in range(h):
        t = y / (h - 1)
        r = top[0] + (bot[0] - top[0]) * t
        g = top[1] + (bot[1] - top[1]) * t
        b = top[2] + (bot[2] - top[2]) * t
        for x in range(w):
            k = n[y, x, 0]
            px[x, y] = (max(0, min(255, int(r + k))), max(0, min(255, int(g + k))),
                        max(0, min(255, int(b + k))))
    return img.convert('RGBA')


def glow(d, cx, cy, rx, ry, color, alpha, steps=12):
    for i in range(steps, 0, -1):
        k = i / steps
        a = int(alpha * (1 - k) ** 1.5)
        d.ellipse([cx - rx * k, cy - ry * k, cx + rx * k, cy + ry * k], fill=color + (a,))


# ==================== ФОН ПОЛЯ 640x640 ====================
S = 640
bg = vgrad(S, S, (16, 20, 14), (10, 12, 10), seed=17)
# аномальные пятна ТОЛЬКО по краям (центр чистый для фигур игры)
edge = Image.new('RGBA', (S, S), (0, 0, 0, 0))
ed = ImageDraw.Draw(edge)
spots = [(40, 50, 130, 90, (150, 70, 30), 46), (600, 60, 110, 80, (90, 130, 60), 40),
         (60, 590, 140, 90, (120, 90, 160), 38), (580, 580, 130, 90, (60, 120, 140), 40),
         (320, 20, 200, 60, (160, 110, 40), 30), (320, 620, 220, 60, (90, 60, 110), 32)]
for cx, cy, rx, ry, col, a in spots:
    glow(ed, cx, cy, rx, ry, col, a)
edge = edge.filter(ImageFilter.GaussianBlur(34))
bg.alpha_composite(edge)
# сетка-миллиметровка еле заметная (игровое поле читается)
gd = ImageDraw.Draw(bg, 'RGBA')
for k in range(0, S, 32):
    gd.line([(k, 0), (k, S)], fill=(120, 130, 110, 9), width=1)
    gd.line([(0, k), (S, k)], fill=(120, 130, 110, 9), width=1)
# виньетка мягкая
vig = Image.new('L', (S, S), 0)
dv = ImageDraw.Draw(vig)
dv.rectangle([0, 0, S, S], fill=70)
dv.ellipse([-S * 0.25, -S * 0.25, S * 1.25, S * 1.25], fill=0)
vig = vig.filter(ImageFilter.GaussianBlur(50))
dark = Image.new('RGBA', (S, S), (0, 0, 0, 255))
dark.putalpha(vig)
bg.alpha_composite(dark)
bg.convert('RGB').save(os.path.join(OUT, 'event_field_bg.png'))
print('FIELD BG OK')

# ==================== РАМКА ПОЛЯ 640x640 (оверлей) ====================
fr = Image.new('RGBA', (S, S), (0, 0, 0, 0))
fd = ImageDraw.Draw(fr)
m = 6
fd.rectangle([m, m, S - m, S - m], outline=(70, 48, 16, 255), width=8)
fd.rectangle([m + 2, m + 2, S - m - 2, S - m - 2], outline=HAZARD + (230,), width=4)
fd.rectangle([m + 10, m + 10, S - m - 10, S - m - 10], outline=(120, 80, 160, 70), width=1)
# уголки-скобы
L = 64
for (cx, cy, sx, sy) in [(m, m, 1, 1), (S - m, m, -1, 1), (m, S - m, 1, -1), (S - m, S - m, -1, -1)]:
    fd.line([(cx, cy), (cx + sx * L, cy)], fill=GOLD + (255,), width=7)
    fd.line([(cx, cy), (cx, cy + sy * L)], fill=GOLD + (255,), width=7)
    fd.ellipse([cx + sx * L - 5 - sx * 6, cy - 4, cx + sx * L - sx * 2, cy + 4],
               fill=GOLD + (200,))
fr.save(os.path.join(OUT, 'event_field_frame.png'))
print('FIELD FRAME OK')

# ==================== ШАПКА-БАННЕР 940x110 ====================
BW, BH = 940, 110
b = vgrad(BW, BH, (20, 14, 10), (44, 24, 12), seed=23)
fog = Image.new('RGBA', (BW, BH), (0, 0, 0, 0))
fdog = ImageDraw.Draw(fog)
glow(fdog, 130, 55, 220, 70, (200, 90, 40), 45)
glow(fdog, 810, 55, 220, 70, (160, 70, 30), 40)
glow(fdog, 470, 45, 280, 60, (220, 120, 50), 28)
fog = fog.filter(ImageFilter.GaussianBlur(36))
b.alpha_composite(fog)
band = Image.new('RGBA', (BW, BH), (0, 0, 0, 0))
bd = ImageDraw.Draw(band)
bd.rectangle([80, 12, BW - 80, BH - 12], fill=(10, 6, 4, 150))
band = band.filter(ImageFilter.GaussianBlur(5))
b.alpha_composite(band)
# шестерня-орнамент слева, изолинии справа (мини-игры = техника)
od = ImageDraw.Draw(b, 'RGBA')
cx, cy = 64, 55
od.ellipse([cx - 26, cy - 26, cx + 26, cy + 26], outline=HAZARD + (180,), width=5)
for i in range(8):
    ang = i * 3.14159 / 4
    od.line([cx + 26 * __import__('math').cos(ang), cy + 26 * __import__('math').sin(ang),
             cx + 36 * __import__('math').cos(ang), cy + 36 * __import__('math').sin(ang)],
            fill=HAZARD + (180,), width=5)
od.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], outline=GOLD + (220,), width=3)
for i in range(4):
    rr = 14 + i * 10
    od.arc([BW - 64 - rr, cy - rr, BW - 64 + rr, cy + rr], 210, 330,
           fill=(232, 178, 58, 90 - i * 15), width=3)
od.line([14, 5, BW - 14, 5], fill=HAZARD + (200,), width=2)
od.line([14, BH - 5, BW - 14, BH - 5], fill=HAZARD + (150,), width=2)


def torn(img, side, lo, hi):
    w, h = img.size
    d = ImageDraw.Draw(img)
    x = 0
    while x < w:
        w2 = int(rng.integers(24, 60))
        h2 = int(rng.integers(lo, hi))
        if side == 'top':
            d.polygon([(x, 0), (x + w2, 0), (x + w2 // 2, h2)], fill=(6, 5, 4, 255))
        else:
            d.polygon([(x, h), (x + w2, h), (x + w2 // 2, h - h2)], fill=(6, 5, 4, 255))
        x += w2


torn(b, 'top', 5, 14)
torn(b, 'bottom', 5, 14)
b.save(os.path.join(OUT, 'event_head_banner.png'))
print('BANNER OK')

# ==================== РАМКА ПОПАПОВ 96x48 (9-патч) ====================
PW, PH = 96, 48
pf = Image.new('RGBA', (PW, PH), (0, 0, 0, 0))
pd = ImageDraw.Draw(pf)
pd.rounded_rectangle([2, 2, PW - 2, PH - 2], radius=8, fill=(16, 12, 8, 225),
                     outline=(70, 48, 16, 255), width=4)
pd.rounded_rectangle([4, 4, PW - 4, PH - 4], radius=6, outline=GOLD + (255,), width=2)
pd.line([(10, 5), (PW - 10, 5)], fill=(255, 220, 130, 200), width=1)
pf.save(os.path.join(OUT, 'popup_frame.png'))
print('POPUP FRAME OK')

# ==================== СТРЕЛКИ 20px ====================
for name, rot in (('arrow_left', 0), ('arrow_right', 180)):
    ar = Image.new('RGBA', (20, 20), (0, 0, 0, 0))
    ad = ImageDraw.Draw(ar)
    ad.polygon([(14, 3), (14, 17), (5, 10)], fill=GOLD + (255,),
               outline=(120, 84, 24, 255))
    ar = ar.rotate(rot)
    ar.save(os.path.join(OUT, f'{name}.png'))
print('ARROWS OK')
