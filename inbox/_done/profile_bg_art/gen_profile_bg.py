# -*- coding: utf-8 -*-
# Фон ПРОФИЛЯ («Сканер личности»): тёмный терминальный бетон + зелёная
# подсветка сверху + тонкая миллиметровка + виньетка. Процедурный PIL, CC0.
import random

from PIL import Image, ImageDraw, ImageFilter

W, H = 1280, 720
rng = random.Random(42)
img = Image.new('RGB', (W, H), (12, 15, 12))
d = ImageDraw.Draw(img)

# Бетонные панели (вертикальные секции, как в гильдии, но зеленее)
for x in range(0, W, 110):
    base = 17 + rng.randint(-2, 3)
    d.rectangle([x, 0, x + 108, H], fill=(base, base + 3, base + 1))
    d.line([(x, 0), (x, H)], fill=(8, 10, 8))
for y in range(0, H, 140):
    d.line([(0, y), (W, y)], fill=(8, 10, 8))

# Миллиметровка терминала (едва заметная зелёная сетка)
for x in range(0, W, 40):
    d.line([(x, 0), (x, H)], fill=(18, 26, 18))
for y in range(0, H, 40):
    d.line([(0, y), (W, y)], fill=(18, 26, 18))

# Зелёная подсветка терминала сверху (фирменный цвет профиля)
glow = Image.new('L', (W, H), 0)
gd = ImageDraw.Draw(glow)
gd.ellipse([W * 0.2, -H * 0.22, W * 0.8, H * 0.20], fill=130)
glow = glow.filter(ImageFilter.GaussianBlur(90))
green = Image.new('RGB', (W, H), (18, 42, 22))
img = Image.composite(green, img, glow)
d = ImageDraw.Draw(img)

# Сканирующие полосы (диагональные слабые штрихи справа, как у сканера)
for i in range(6):
    x0 = W - 140 + i * 18
    d.line([(x0, H * 0.15), (x0 + 60, H * 0.5)], fill=(20, 34, 22), width=3)

# Виньетка
vig = Image.new('L', (W, H), 0)
vd = ImageDraw.Draw(vig)
vd.rectangle([0, 0, W, H], fill=100)
vd.ellipse([-W * 0.2, -H * 0.15, W * 1.2, H * 1.1], fill=0)
vig = vig.filter(ImageFilter.GaussianBlur(80))
dark = Image.new('RGB', (W, H), (5, 7, 5))
img = Image.composite(dark, img, vig)

img.save('profile_bg.png')
print('profile_bg.png OK', img.size)
