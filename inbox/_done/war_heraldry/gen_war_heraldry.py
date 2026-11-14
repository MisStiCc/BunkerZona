# -*- coding: utf-8 -*-
# ЗАДАЧА 47: гербы вражеских гильдий 8шт 256px. Щит + эмблема, тёмная
# база + один яркий цвет на герб. WAR_ENEMY_ADJ/NOUN дух: клык, ворон,
# шторм, легион, ковчег, кислота, ночь, железо.
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = r'E:\StalkerRevert\StalkerRevert\inbox\war_heraldry'
os.makedirs(OUT, exist_ok=True)
S = 256
rng = np.random.default_rng(4747)


def shield_path(d, inset=0, col=None):
    """Щит-силуэт (готический) с зубцами по верхней кромке."""
    m = 14 + inset
    w = S - 2 * m
    top = m
    mid_y = S * 0.42
    bot_y = S - m - 6
    pts = [
        (m, top), (m + w * 0.12, top - 8), (m + w * 0.24, top),  # зубец
        (m + w * 0.38, top - 8), (m + w * 0.5, top), (m + w * 0.62, top - 8),
        (m + w * 0.76, top), (m + w * 0.88, top - 8), (m + w, top),
        (m + w, mid_y),
    ]
    # низ: сход к острию
    steps = 14
    for i in range(steps + 1):
        t = i / steps
        y = mid_y + (bot_y - mid_y) * t
        x = m + w / 2 + (w / 2) * (1 - t) ** 1.25
        pts.append((x, y))
    d.polygon(pts, fill=col)


def base_shield(accent, emblem_fn, bg_tint=(30, 32, 38)):
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    # тень
    sh = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    shield_path(sd, inset=-6, col=(0, 0, 0, 160))
    sh = sh.filter(ImageFilter.GaussianBlur(5))
    img.alpha_composite(sh)
    # щит: тёмная база + металлический обод
    d = ImageDraw.Draw(img)
    shield_path(d, col=bg_tint + (255,))
    # фактура: вертикальные тёмные полосы внутри щита
    tex = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    td = ImageDraw.Draw(tex)
    td.polygon([(14, 14), (S - 14, 14), (S - 14, S * 0.42),
                (S / 2, S - 20), (14, S * 0.42)], fill=(0, 0, 0, 60))
    for x in range(20, S - 14, 22):
        td.line([(x, 14), (x, S * 0.45)], fill=(0, 0, 0, 50), width=3)
    img.alpha_composite(tex)
    # акцентная кайма внутри
    d = ImageDraw.Draw(img)
    shield_path(d, inset=7, col=None)
    inner = [(14 + 7, 14 + 7), (S - 14 - 7, 14 + 7), (S - 14 - 7, S * 0.42),
             (S / 2, S - 20 - 7), (14 + 7, S * 0.42)]
    d.line(inner, fill=accent + (200,), width=3)
    # эмблема
    emblem_fn(d, accent)
    # виньетка-блик
    gl = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gl)
    glow(gd, S / 2, S * 0.38, 90, 80, accent, 40)
    img.alpha_composite(gl)
    a = np.array(img).astype(np.int16)
    n = rng.integers(-3, 4, (S, S, 1))
    a[..., :3] = np.clip(a[..., :3] + n, 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def glow(d, cx, cy, rx, ry, color, alpha, steps=10):
    for i in range(steps, 0, -1):
        k = i / steps
        a = int(alpha * (1 - k) ** 1.5)
        d.ellipse([cx - rx * k, cy - ry * k, cx + rx * k, cy + ry * k], fill=color + (a,))


def em_fang(d, acc):
    # клык: изогнутый белый клык на акцентном круге
    d.ellipse([78, 68, 178, 168], fill=(20, 20, 24, 255), outline=acc + (255,))
    d.polygon([(112, 84), (140, 84), (130, 160), (118, 160)], fill=(235, 230, 215, 255))
    d.polygon([(112, 84), (122, 84), (118, 160), (112, 120)], fill=(200, 195, 180, 255))


def em_raven(d, acc):
    # ворон: крупный профиль головы с клювом и крылом
    d.ellipse([78, 68, 178, 168], fill=(20, 20, 24, 255), outline=acc + (255,))
    c = (222, 222, 232, 255)
    cd = (40, 40, 52, 255)
    # шея/голова
    d.ellipse([96, 86, 148, 146], fill=c)
    # клюв клином
    d.polygon([(140, 100), (172, 112), (140, 122)], fill=(170, 170, 182, 255))
    # крыло вверх-назад
    d.polygon([(104, 130), (96, 96), (116, 108), (112, 88), (128, 106),
               (132, 96), (138, 118), (128, 138)], fill=cd)
    # перья хвоста
    d.polygon([(104, 138), (84, 156), (110, 150)], fill=cd)
    # глаз — яркая точка
    d.ellipse([136, 100, 146, 110], fill=acc + (255,))
    d.ellipse([139, 103, 143, 107], fill=(10, 10, 14, 255))


def em_storm(d, acc):
    # шторм: молния в круге
    d.ellipse([78, 68, 178, 168], fill=(20, 20, 24, 255), outline=acc + (255,))
    d.polygon([(126, 80), (150, 80), (132, 116), (154, 116), (108, 160),
               (120, 124), (102, 124)], fill=acc + (255,))


def em_legion(d, acc):
    # легион: три шеврона
    d.ellipse([78, 68, 178, 168], fill=(20, 20, 24, 255), outline=acc + (255,))
    for i, y in enumerate((92, 116, 140)):
        w = 34 - i * 6
        d.line([(128 - w, y), (128, y + 14), (128 + w, y)],
               fill=acc + (255 - i * 50,), width=8)


def em_arc(d, acc):
    # ковчег: корабь-ковчег с окнами
    d.ellipse([78, 68, 178, 168], fill=(20, 20, 24, 255), outline=acc + (255,))
    d.polygon([(88, 142), (168, 142), (156, 112), (100, 112)], fill=acc + (255,))
    d.rectangle([104, 88, 152, 112], fill=(16, 16, 20, 255), outline=acc + (255,))
    for wx in (112, 126, 140):
        d.rectangle([wx, 94, wx + 8, 106], fill=acc + (255,))


def em_acid(d, acc):
    # кислота: капля-череп
    d.ellipse([78, 68, 178, 168], fill=(20, 20, 24, 255), outline=acc + (255,))
    d.polygon([(128, 78), (158, 118), (148, 152), (108, 152), (98, 118)],
              fill=acc + (255,))
    d.ellipse([114, 116, 124, 126], fill=(16, 20, 14, 255))
    d.ellipse([132, 116, 142, 126], fill=(16, 20, 14, 255))
    d.line([(118, 140), (128, 140), (138, 140)], fill=(16, 20, 14, 255), width=3)


def em_night(d, acc):
    # ночь: полумесяц со звездой
    d.ellipse([78, 68, 178, 168], fill=(20, 20, 24, 255), outline=acc + (255,))
    d.ellipse([94, 78, 162, 156], fill=acc + (255,))
    d.ellipse([110, 72, 170, 150], fill=(20, 20, 24, 255))
    star = [(150, 92), (154, 100), (162, 102), (154, 106), (150, 114),
            (146, 106), (138, 104), (146, 100)]
    d.polygon(star, fill=(235, 235, 245, 255))


def em_iron(d, acc):
    # железо: шестерня с клепками
    d.ellipse([78, 68, 178, 168], fill=(20, 20, 24, 255), outline=acc + (255,))
    cx, cy, R = 128, 118, 38
    for i in range(8):
        ang = i * math.tau / 8
        d.rectangle([cx + R * math.cos(ang) - 7 - 4, cy + R * math.sin(ang) - 7,
                     cx + R * math.cos(ang) + 7 - 4, cy + R * math.sin(ang) + 7],
                    fill=acc + (255,))
    d.ellipse([cx - R + 4, cy - R + 4, cx + R - 4, cy + R - 4], outline=acc + (255,), width=8)
    d.ellipse([cx - 12, cy - 12, cx + 12, cy + 12], fill=(16, 16, 20, 255),
              outline=acc + (255,))


HERALDRY = {
    'war_fang': (em_fang, (220, 80, 60)),
    'war_raven': (em_raven, (120, 160, 220)),
    'war_storm': (em_storm, (255, 210, 90)),
    'war_legion': (em_legion, (200, 70, 50)),
    'war_arc': (em_arc, (110, 200, 170)),
    'war_acid': (em_acid, (150, 220, 70)),
    'war_night': (em_night, (140, 120, 230)),
    'war_iron': (em_iron, (170, 175, 185)),
}
for name, (fn, acc) in HERALDRY.items():
    img = base_shield(acc, fn)
    img.save(os.path.join(OUT, name + '.png'))
    print('HERB OK', name)

# лист
files = sorted(f for f in os.listdir(OUT) if f.endswith('.png') and not f.startswith('_review'))
cell = 150
sheet = Image.new('RGB', (cell * 4, cell * 2), (24, 26, 22))
for i, f in enumerate([f for f in files if f.endswith('.png')][:8]):
    img = Image.open(os.path.join(OUT, f)).resize((cell, cell))
    sheet.paste(img, ((i % 4) * cell, (i // 4) * cell), img)
sheet.save(os.path.join(OUT, '_review_heraldry.png'))
print('SHEET OK')
