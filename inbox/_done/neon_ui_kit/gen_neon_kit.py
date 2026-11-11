# -*- coding: utf-8 -*-
# НЕОН-КИТ для панелей (по референсу NEON.DEV, «электра»-версия):
# неоновые фоны, 9-патч рамки со свечением, частицы, бейдж, marquee-полоса.
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = r'E:\StalkerRevert\StalkerRevert\inbox\neon_ui_kit'
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(777)

# палитры: cyan (электра), gold (пропуск), purple (гильдия)
PAL = {
    'cyan': ((10, 16, 22), (6, 10, 16), (90, 200, 255), (140, 230, 255)),
    'gold': ((20, 16, 10), (12, 9, 6), (255, 190, 70), (255, 224, 150)),
    'purple': ((16, 10, 24), (10, 6, 16), (170, 110, 255), (210, 170, 255)),
}


def neon_panel(name, pal, w=900, h=600):
    top, bot, neon, neon_l = pal
    img = Image.new('RGB', (w, h))
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        r = top[0] + (bot[0] - top[0]) * t
        g = top[1] + (bot[1] - top[1]) * t
        b = top[2] + (bot[2] - top[2]) * t
        n = rng.normal(0, 1.8)
        for x in range(w):
            px[x, y] = (max(0, min(255, int(r + n))), max(0, min(255, int(g + n))),
                        max(0, min(255, int(b + n))))
    img = img.convert('RGBA')
    # неоновая сетка: тонкие линии с яркими узлами
    d = ImageDraw.Draw(img, 'RGBA')
    step = 44
    for x in range(step, w, step):
        d.line([(x, 0), (x, h)], fill=neon + (14,), width=1)
    for y in range(step, h, step):
        d.line([(0, y), (w, y)], fill=neon + (10,), width=1)
    # неоновая кромка сверху (glow-полоса)
    glow = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.line([(20, 6), (w - 20, 6)], fill=neon + (255,), width=3)
    glow = glow.filter(ImageFilter.GaussianBlur(4))
    img.alpha_composite(glow)
    glow2 = glow.filter(ImageFilter.GaussianBlur(10))
    img.alpha_composite(glow2)
    # пара неоновых «созвездий» — узлы и связи (жизнь)
    const = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    cd = ImageDraw.Draw(const)
    pts = [(rng.integers(40, w - 40), rng.integers(40, h // 2)) for _ in range(7)]
    for i in range(len(pts) - 1):
        cd.line([pts[i], pts[i + 1]], fill=neon + (36,), width=1)
    for p in pts:
        cd.ellipse([p[0] - 2, p[1] - 2, p[0] + 2, p[1] + 2], fill=neon_l + (180,))
        cd.ellipse([p[0] - 5, p[1] - 5, p[0] + 5, p[1] + 5], fill=neon + (60,))
    const = const.filter(ImageFilter.GaussianBlur(0.6))
    img.alpha_composite(const)
    # виньетка
    vig = Image.new('L', (w, h), 0)
    dv = ImageDraw.Draw(vig)
    dv.rectangle([0, 0, w, h], fill=85)
    dv.ellipse([-w * 0.3, -h * 0.3, w * 1.3, h * 1.3], fill=0)
    vig = vig.filter(ImageFilter.GaussianBlur(60))
    dark = Image.new('RGBA', (w, h), (0, 0, 0, 255))
    dark.putalpha(vig)
    img.alpha_composite(dark)
    img.convert('RGB').save(os.path.join(OUT, f'panel_{name}.png'))
    print('PANEL OK', name)


for k, pal in PAL.items():
    neon_panel(k, pal)


def neon_frame(name, neon, neon_l, w=140, h=88):
    f = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(f)
    cut = 14
    pts = [(cut, 4), (w - cut, 4), (w - 4, cut), (w - 4, h - cut),
           (w - cut, h - 4), (cut, h - 4), (4, h - cut), (4, cut), (cut, 4)]
    d.polygon(pts, fill=(10, 12, 16, 215))
    # неоновая кромка: яркая линия + широкий мягкий glow
    d.line(pts, fill=neon + (255,), width=2)
    glow = f.filter(ImageFilter.GaussianBlur(6))
    f.alpha_composite(glow)
    gd = ImageDraw.Draw(f)
    gd.line(pts, fill=neon_l + (255,), width=2)
    # угловые яркие точки
    for (bx, by) in [(cut, cut), (w - cut, cut), (cut, h - cut), (w - cut, h - cut)]:
        gd.ellipse([bx - 3, by - 3, bx + 3, by + 3], fill=neon_l + (255,))
        gd.ellipse([bx - 6, by - 6, bx + 6, by + 6], fill=neon + (70,))
    f.save(os.path.join(OUT, f'frame_{name}.png'))
    print('FRAME OK', name)


for k, pal in PAL.items():
    neon_frame(k, pal[2], pal[3])


def spark(color, color_l, name):
    s = 32
    img = Image.new('RGBA', (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([s//2 - 9, s//2 - 9, s//2 + 9, s//2 + 9], fill=color + (90,))
    d.ellipse([s//2 - 5, s//2 - 5, s//2 + 5, s//2 + 5], fill=color + (170,))
    d.ellipse([s//2 - 2, s//2 - 2, s//2 + 2, s//2 + 2], fill=color_l + (255,))
    img.save(os.path.join(OUT, f'spark_{name}.png'))
    print('SPARK OK', name)


spark((90, 200, 255), (180, 240, 255), 'cyan')
spark((255, 190, 70), (255, 230, 160), 'gold')
spark((170, 110, 255), (220, 180, 255), 'purple')


# бейдж «пульсирующая плашка» 240x44
def badge(name, neon, neon_l, text_zone=True):
    w, h = 240, 44
    b = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(b)
    d.rounded_rectangle([2, 2, w - 2, h - 2], radius=10, fill=(8, 10, 14, 230),
                        outline=neon + (255,), width=2)
    # мигающие точки-индикаторы слева (три, разной яркости — «живой» статус)
    for i, al in enumerate((255, 150, 80)):
        d.ellipse([14 + i * 12, h // 2 - 3, 20 + i * 12, h // 2 + 3], fill=neon_l + (al,))
    # зона текста — пустая (Label поверх)
    b.save(os.path.join(OUT, f'badge_{name}.png'))
    print('BADGE OK', name)


badge('cyan', PAL['cyan'][2], PAL['cyan'][3])
badge('gold', PAL['gold'][2], PAL['gold'][3])


# marquee-полоса 820x36 (подложка бегущей строки)
def marquee(name, neon):
    w, h = 820, 36
    m = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 4, w, h - 4], radius=8, fill=(8, 10, 14, 200))
    d.line([(0, 4), (0, h - 4)], fill=neon + (200,), width=2)
    # стрелки-разделители
    for x in range(30, w - 20, 130):
        d.polygon([(x, h // 2 - 4), (x + 6, h // 2), (x, h // 2 + 4)], fill=neon + (150,))
    m.save(os.path.join(OUT, f'marquee_{name}.png'))
    print('MARQUEE OK', name)


marquee('cyan', PAL['cyan'][2])
marquee('gold', PAL['gold'][2])
print('KIT DONE')
