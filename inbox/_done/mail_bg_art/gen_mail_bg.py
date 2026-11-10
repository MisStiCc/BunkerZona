# -*- coding: utf-8 -*-
# Фон ПОЧТЫ БУНКЕРА: дощатая стена + лампа + пришпиленные бумажки-уведомления
# + конверты. Процедурный PIL, CC0 (тот же стиль, что gen_storage_art.py).
import math
import random

from PIL import Image, ImageDraw, ImageFilter

W, H = 640, 700
rng = random.Random(114)
img = Image.new('RGB', (W, H), (16, 20, 15))
d = ImageDraw.Draw(img)

# Дощатая стена (горизонтальные доски, как на складе)
plank_h = 56
for y in range(0, H, plank_h):
    base = 26 + rng.randint(-4, 5)
    d.rectangle([0, y, W, y + plank_h - 2], fill=(base + 6, base + 9, base + 5))
    for x in range(0, W, 46):
        g = rng.randint(-5, 6)
        d.line([(x, y), (x, y + plank_h - 2)], fill=(base + 4 + g, base + 7 + g, base + 3 + g))
    d.line([(0, y + plank_h - 2), (W, y + plank_h - 2)], fill=(8, 10, 8))

# Тёплое пятно лампы сверху по центру
glow = Image.new('L', (W, H), 0)
gd = ImageDraw.Draw(glow)
gd.ellipse([W * 0.22, -H * 0.18, W * 0.78, H * 0.30], fill=150)
glow = glow.filter(ImageFilter.GaussianBlur(90))
warm = Image.new('RGB', (W, H), (58, 48, 26))
img = Image.composite(warm, img, glow)
d = ImageDraw.Draw(img)

# Пришпиленные бумажки-уведомления (слегка повёрнутые, с текстовыми строками)
notices = [(70, 120, -4), (390, 90, 3), (120, 380, 2), (430, 330, -3), (300, 540, -2)]
for nx, ny, rot in notices:
    nw, nh = 150, 96
    paper = Image.new('RGB', (nw, nh), (196, 188, 160))
    pd = ImageDraw.Draw(paper)
    for ly in range(14, nh - 10, 12):
        wline = nw - 24 - rng.randint(0, 44)
        pd.line([(12, ly), (12 + wline, ly)], fill=(96, 92, 76), width=2)
    pd.rectangle([0, 0, nw - 1, nh - 1], outline=(120, 112, 90))
    pin = 5
    pd.ellipse([nw // 2 - pin, 4, nw // 2 + pin, 4 + pin * 2], fill=(150, 40, 36))
    paper = paper.rotate(rot, expand=True, fillcolor=(20, 24, 18))
    img.paste(paper, (nx, ny))

# Пара конвертов тускло
for ex, ey in [(500, 560), (60, 590)]:
    d.polygon([(ex, ey), (ex + 74, ey), (ex + 74, ey + 48), (ex, ey + 48)], fill=(168, 156, 122))
    d.polygon([(ex, ey), (ex + 37, ey + 26), (ex + 74, ey)], outline=(110, 102, 80))
    d.line([(ex, ey + 48), (ex + 30, ey + 22)], fill=(110, 102, 80))
    d.line([(ex + 74, ey + 48), (ex + 44, ey + 22)], fill=(110, 102, 80))

# Виньетка по краям
vig = Image.new('L', (W, H), 0)
vd = ImageDraw.Draw(vig)
vd.rectangle([0, 0, W, H], fill=110)
vd.ellipse([-W * 0.25, -H * 0.18, W * 1.25, H * 1.14], fill=0)
vig = vig.filter(ImageFilter.GaussianBlur(70))
dark = Image.new('RGB', (W, H), (6, 8, 6))
img = Image.composite(dark, img, vig)

img.save('mail_bg.png')
print('mail_bg.png OK', img.size)
