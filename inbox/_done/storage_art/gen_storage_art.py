# -*- coding: utf-8 -*-
# ПАК СКЛАДА (ui/lab/storage_panel.gd не имеет ни одного ассета):
# фон панели + сундук закрытый/открытый + мешок корма. PIL, CC0.
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = r'E:\StalkerRevert\StalkerRevert\inbox\storage_art'
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(303)

GOLD = (232, 178, 58)
WOOD = (96, 66, 38)
WOOD_D = (66, 44, 26)
BRONZE = (150, 108, 52)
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


def plank_lines(img, w, h, step=26, alpha=115):
    """Доски: горизонтальные линии + зерно."""
    d = ImageDraw.Draw(img, 'RGBA')
    for y in range(0, h, step):
        d.line([(0, y), (w, y)], fill=(20, 14, 8, alpha), width=2)
        # сучки
        for _ in range(3):
            x = int(rng.integers(10, w - 10))
            yy = y + int(rng.integers(6, step - 6))
            d.ellipse([x - 3, yy - 2, x + 3, yy + 2], fill=(46, 32, 18, 130))
    return img


# ==================== ФОН ПАНЕЛИ 640x700 ====================
W, H = 640, 700
bg = vgrad(W, H, (44, 36, 26), (20, 26, 18), seed=7)
bg = plank_lines(bg, W, H)
# тёплое пятно лампы сверху по центру
lamp = Image.new('RGBA', (W, H), (0, 0, 0, 0))
ld = ImageDraw.Draw(lamp)
for i in range(12, 0, -1):
    k = i / 12
    a = int(60 * (1 - k) ** 1.4)
    ld.ellipse([W // 2 - 260 * k, -80, W // 2 + 260 * k, 160 + 120 * k],
               fill=(232, 170, 70, a))
lamp = lamp.filter(ImageFilter.GaussianBlur(50))
bg.alpha_composite(lamp)
# болотная кайма снизу (серия)
sw = Image.new('RGBA', (W, H), (0, 0, 0, 0))
sd = ImageDraw.Draw(sw)
sd.rectangle([0, H - 26, W, H], fill=(*SWAMP, 90))
sw = sw.filter(ImageFilter.GaussianBlur(8))
bg.alpha_composite(sw)
# виньетка
vig = Image.new('L', (W, H), 0)
dv = ImageDraw.Draw(vig)
dv.rectangle([0, 0, W, H], fill=95)
dv.ellipse([-W * 0.35, -H * 0.3, W * 1.35, H * 1.3], fill=0)
vig = vig.filter(ImageFilter.GaussianBlur(60))
dark = Image.new('RGBA', (W, H), (0, 0, 0, 255))
dark.putalpha(vig)
bg.alpha_composite(dark)
bg.convert('RGB').save(os.path.join(OUT, 'storage_bg.png'))
print('BG OK')


# ==================== СУНДУК 128px ====================
def chest(opened):
    S = 128
    c = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(c)
    # корпус
    bx0, bx1, by0, by1 = 18, 110, 62, 112
    d.rounded_rectangle([bx0, by0, bx1, by1], radius=8, fill=WOOD, outline=WOOD_D, width=3)
    # доски корпуса
    for x in (46, 74, 96):
        d.line([(x, by0 + 4), (x, by1 - 4)], fill=WOOD_D + (160,), width=2)
    if opened:
        # открытая крышка откинута назад
        d.rounded_rectangle([22, 16, 106, 48], radius=8, fill=WOOD_D, outline=(40, 28, 16, 255), width=3)
        d.rounded_rectangle([26, 20, 102, 44], radius=6, fill=(50, 34, 20, 255))
        # свечение изнутри
        glow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        for i in range(10, 0, -1):
            k = i / 10
            a = int(150 * (1 - k) ** 1.4)
            gd.ellipse([64 - 40 * k, 46 - 22 * k, 64 + 40 * k, 66 + 22 * k],
                       fill=(255, 214, 110, a))
        glow = glow.filter(ImageFilter.GaussianBlur(6))
        c.alpha_composite(glow)
        d.arc([bx0, by0 - 2, bx1, by0 + 30], 0, 180, fill=WOOD_D + (255,), width=4)
    else:
        # закрытая крышка-полукруг
        d.rounded_rectangle([18, 30, 110, 68], radius=16, fill=WOOD,
                            outline=WOOD_D, width=3)
        d.line([(22, 50), (106, 50)], fill=WOOD_D + (180,), width=2)
    # бронзовые полосы
    d.rectangle([bx0 + 6, (by0 + by1) // 2 - 4, bx1 - 6, (by0 + by1) // 2 + 4],
                fill=BRONZE + (255,))
    d.rectangle([30, by0, 42, by1], fill=BRONZE + (230,))
    d.rectangle([86, by0, 98, by1], fill=BRONZE + (230,))
    # замок
    d.rounded_rectangle([56, 58, 72, 78], radius=4, fill=GOLD + (255,),
                        outline=(90, 62, 20, 255), width=2)
    d.ellipse([61, 66, 67, 72], fill=(60, 40, 12, 255))
    # заклёпки
    for (rx, ry) in [(26, 70), (102, 70), (34, 104), (94, 104)]:
        d.ellipse([rx - 3, ry - 3, rx + 3, ry + 3], fill=(210, 160, 80, 220))
    return c


chest(False).save(os.path.join(OUT, 'chest_closed.png'))
chest(True).save(os.path.join(OUT, 'chest_open.png'))
print('CHESTS OK')

# ==================== МЕШОК КОРМА 96px ====================
S = 96
fb = Image.new('RGBA', (S, S), (0, 0, 0, 0))
fd = ImageDraw.Draw(fb)
# мешковина
fd.polygon([(24, 30), (72, 30), (80, 84), (16, 84)], fill=(122, 98, 62, 255),
           outline=(78, 60, 36, 255))
fd.polygon([(28, 30), (68, 30), (64, 18), (32, 18)], fill=(96, 76, 46, 255),
           outline=(78, 60, 36, 255))
# стяжка горловины
fd.rectangle([26, 28, 70, 34], fill=(70, 54, 32, 255))
# шов мешка
for y in range(40, 82, 8):
    fd.line([(20, y), (28, y)], fill=(78, 60, 36, 255), width=2)
    fd.line([(68, y), (76, y)], fill=(78, 60, 36, 255), width=2)
# звезда-клеймо
cx, cy, R = 48, 58, 16
pts = []
for i in range(10):
    ang = -3.14159 / 2 + i * 3.14159 / 5
    rr = R if i % 2 == 0 else R * 0.45
    pts.append((cx + rr * __import__('math').cos(ang), cy + rr * __import__('math').sin(ang)))
fd.polygon(pts, fill=(255, 214, 110, 255), outline=(150, 100, 30, 255))
# лёгкое свечение
glow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
for i in range(8, 0, -1):
    k = i / 8
    a = int(90 * (1 - k) ** 1.5)
    gd.ellipse([cx - 24 * k, cy - 24 * k, cx + 24 * k, cy + 24 * k],
               fill=(255, 214, 110, a))
glow = glow.filter(ImageFilter.GaussianBlur(5))
fb.alpha_composite(glow)
fb.save(os.path.join(OUT, 'icon_feed.png'))
print('FEED OK')
