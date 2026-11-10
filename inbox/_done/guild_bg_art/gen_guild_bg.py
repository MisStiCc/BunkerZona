# -*- coding: utf-8 -*-
# Фон ГИЛЬДИИ (обзор/босс/чат): тёмный бункер + фиолетовая подсветка Монолита
# (фирменный цвет оверлея), вымпелы-полосы по краям. Процедурный PIL, CC0.
import random

from PIL import Image, ImageDraw, ImageFilter

W, H = 640, 700
rng = random.Random(23)
img = Image.new('RGB', (W, H), (17, 14, 22))
d = ImageDraw.Draw(img)

# Бетонные блоки стены (вертикальные панели с швами)
for x in range(0, W, 96):
    base = 22 + rng.randint(-3, 4)
    d.rectangle([x, 0, x + 94, H], fill=(base + 2, base, base + 6))
    d.line([(x, 0), (x, H)], fill=(10, 8, 14))
for y in range(0, H, 120):
    d.line([(0, y), (W, y)], fill=(10, 8, 14))

# Фиолетовое свечение Монолита сверху (фирменный цвет гильдии)
glow = Image.new('L', (W, H), 0)
gd = ImageDraw.Draw(glow)
gd.ellipse([W * 0.28, -H * 0.14, W * 0.72, H * 0.24], fill=140)
glow = glow.filter(ImageFilter.GaussianBlur(80))
violet = Image.new('RGB', (W, H), (44, 26, 66))
img = Image.composite(violet, img, glow)
d = ImageDraw.Draw(img)

# Вымпелы-полосы по верхним углам (тёмно-пурпурные, как эмблема)
for cx, dirn in [(70, -1), (W - 70, 1)]:
    for i in range(4):
        px = cx + dirn * i * 26
        col = (58 - i * 6, 30 - i * 3, 84 - i * 6)
        d.polygon([(px - 9, 26), (px + 9, 26), (px + 9, 96 + i * 10),
                   (px, 110 + i * 10), (px - 9, 96 + i * 10)], fill=col)

# Силуэт Монолита по центру-верху (тёмный, едва видимый)
d.polygon([(W * 0.5 - 26, 40), (W * 0.5 + 26, 40), (W * 0.5 + 34, 190),
           (W * 0.5 - 34, 190)], fill=(30, 22, 42))
d.polygon([(W * 0.5 - 26, 40), (W * 0.5, 26), (W * 0.5 + 26, 40),
           (W * 0.5, 52)], fill=(38, 28, 54))

# Виньетка
vig = Image.new('L', (W, H), 0)
vd = ImageDraw.Draw(vig)
vd.rectangle([0, 0, W, H], fill=100)
vd.ellipse([-W * 0.25, -H * 0.18, W * 1.25, H * 1.14], fill=0)
vig = vig.filter(ImageFilter.GaussianBlur(70))
dark = Image.new('RGB', (W, H), (7, 5, 10))
img = Image.composite(dark, img, vig)

img.save('guild_bg.png')
print('guild_bg.png OK', img.size)
