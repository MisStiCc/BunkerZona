# -*- coding: utf-8 -*-
# БЕСТИАРИЙ: композ 612px — авто-кроп головы из прозрачного рендера,
# градиент категории, свечение, виньетка, тёмная рамка (серия boss_portraits).
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, 'portrait_raw')
OUT = os.path.join(HERE, 'portraits')
os.makedirs(OUT, exist_ok=True)
S = 612

# фон по «семейству» (ваниль) и по роли (восьмёрка v2)
BG = {
    'zombie': ((18, 30, 14), (48, 68, 40)),
    'dog_mutant': ((30, 22, 12), (78, 56, 30)),
    'flesh': ((34, 12, 12), (88, 36, 34)),
    'snork_mutant': ((14, 28, 16), (44, 72, 42)),
    'pseudodog': ((24, 24, 22), (64, 62, 58)),
    'poltergeist': ((22, 14, 34), (58, 38, 88)),
    'controller_mutant': ((30, 14, 38), (74, 40, 96)),
    'bloodsucker': ((30, 8, 10), (80, 26, 28)),
    'chimera': ((30, 16, 10), (84, 44, 26)),
    'pseudogiant': ((26, 24, 18), (68, 64, 52)),
    'kremen': ((30, 34, 38), (70, 68, 54)),
    'rzhavnik': ((30, 34, 38), (86, 62, 40)),
    'sporonosets': ((14, 32, 18), (44, 74, 36)),
    'chrevo': ((14, 32, 18), (70, 40, 56)),
    'iskropluy': ((36, 16, 12), (86, 42, 18)),
    'kosar': ((36, 16, 12), (70, 44, 30)),
    'mayak': ((22, 16, 38), (58, 36, 80)),
    'horovod': ((22, 16, 38), (58, 36, 80)),
}


def radial_glow(size, color, alpha):
    g = Image.new('L', (size, size), 0)
    d = ImageDraw.Draw(g)
    for i in range(26, 0, -1):
        k = i / 26
        a = int(alpha * (1 - k) ** 1.7)
        r = int(size * 0.52 * k)
        d.ellipse([size // 2 - r, size // 2 - r, size // 2 + r, size // 2 + r], fill=a)
    layer = Image.new('RGBA', (size, size), color + (0,))
    layer.putalpha(g)
    return layer


for name, (top, bot) in BG.items():
    raw = Image.open(os.path.join(RAW, name + '.png')).convert('RGBA')
    a = np.array(raw.split()[3])
    ys, xs = np.where(a > 12)
    if len(ys) == 0:
        print('EMPTY', name)
        continue
    t, b = ys.min(), ys.max()
    l, r = xs.min(), xs.max()
    h = b - t
    w = r - l
    cx = (l + r) // 2
    # квадратный кроп «головы»: верхняя зона силуэта
    side = int(max(w * 0.84, h * 0.5))
    cy = t + int(h * 0.28)
    x0 = max(0, cx - side // 2)
    y0 = max(0, cy - side // 2)
    head = raw.crop((x0, y0, min(raw.width, x0 + side), min(raw.height, y0 + side)))

    img = Image.new('RGB', (S, S))
    px = img.load()
    for y in range(S):
        tt = y / (S - 1)
        row = (int(top[0] + (bot[0] - top[0]) * tt),
               int(top[1] + (bot[1] - top[1]) * tt),
               int(top[2] + (bot[2] - top[2]) * tt))
        for x in range(S):
            px[x, y] = row
    img = img.convert('RGBA')
    img.alpha_composite(radial_glow(S, (255, 180, 90), 105))
    head.thumbnail((S - 34, S - 34), Image.LANCZOS)
    img.alpha_composite(head, ((S - head.width) // 2, (S - head.height) // 2))
    vig = Image.new('L', (S, S), 0)
    dv = ImageDraw.Draw(vig)
    dv.rectangle([0, 0, S, S], fill=100)
    dv.ellipse([-S * 0.3, -S * 0.3, S * 1.3, S * 1.3], fill=0)
    vig = vig.filter(ImageFilter.GaussianBlur(46))
    dark = Image.new('RGBA', (S, S), (0, 0, 0, 255))
    dark.putalpha(vig)
    img.alpha_composite(dark)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, S - 1, S - 1], outline=(12, 12, 10, 255), width=12)
    img.convert('RGB').save(os.path.join(OUT, name + '.png'))
    print('PORTRAIT OK', name)
print('BESTIARY COMPOSE DONE')
