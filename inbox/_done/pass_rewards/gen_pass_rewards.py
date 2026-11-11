# -*- coding: utf-8 -*-
# ПАК «БОЕВОЙ ПРОПУСК»: 5 сундуков трека (128px) + 9 иконок премиум-наград
# (96px) + баннер шапки (940x120). PIL, CC0. Стилистика: золото+сталь.
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = r'E:\StalkerRevert\StalkerRevert\inbox\pass_rewards'
os.makedirs(OUT, exist_ok=True)
os.makedirs(os.path.join(OUT, 'chests'), exist_ok=True)
os.makedirs(os.path.join(OUT, 'rewards'), exist_ok=True)
rng = np.random.default_rng(2026)

GOLD = (232, 178, 58)
GOLD_L = (255, 214, 110)
STEEL = (108, 112, 108)
WOOD = (110, 78, 44)
WOOD_D = (72, 50, 28)


def glow(d, cx, cy, rx, ry, color, alpha, steps=12):
    for i in range(steps, 0, -1):
        k = i / steps
        a = int(alpha * (1 - k) ** 1.5)
        d.ellipse([cx - rx * k, cy - ry * k, cx + rx * k, cy + ry * k], fill=color + (a,))


# ==================== СУНДУКИ 128px ====================
def chest(kind, body, dark, metal, lid_deco=None, emblem=None):
    S = 128
    c = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(c)
    bx0, bx1, by0, by1 = 16, 112, 60, 114
    # корпус
    d.rounded_rectangle([bx0, by0, bx1, by1], radius=7, fill=body, outline=dark, width=3)
    # крышка
    d.rounded_rectangle([18, 28, 110, 66], radius=14, fill=body, outline=dark, width=3)
    d.line([(22, 48), (106, 48)], fill=dark + (200,), width=2)
    # металлические полосы
    d.rectangle([bx0 + 4, (by0 + by1) // 2 - 4, bx1 - 4, (by0 + by1) // 2 + 4], fill=metal)
    d.rectangle([28, 28, 40, 114], fill=metal)
    d.rectangle([88, 28, 100, 114], fill=metal)
    d.rectangle([28, 30, 40, 64], fill=body)
    # замок
    d.rounded_rectangle([56, 56, 72, 76], radius=3, fill=GOLD, outline=(90, 62, 20, 255), width=2)
    d.ellipse([61, 64, 67, 70], fill=(60, 40, 12, 255))
    # заклёпки
    for (rx, ry) in [(24, 68), (104, 68), (32, 106), (96, 106)]:
        d.ellipse([rx - 3, ry - 3, rx + 3, ry + 3], fill=tuple(min(255, int(v * 1.5)) for v in metal))
    # эмблема на крышке
    if emblem == 'star':
        pts = []
        cx, cy, R = 64, 42, 11
        for i in range(10):
            ang = -math.pi / 2 + i * math.pi / 5
            rr = R if i % 2 == 0 else R * 0.45
            pts.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
        d.polygon(pts, fill=(214, 60, 50, 255), outline=(90, 24, 20, 255))
    elif emblem == 'atom':
        d.ellipse([56, 34, 72, 50], outline=(90, 140, 200, 255), width=2)
        d.ellipse([52, 38, 76, 46], outline=(90, 140, 200, 255), width=2)
        d.ellipse([56, 38, 72, 46], outline=(90, 140, 200, 255), width=2)
    elif emblem == 'skull':
        d.ellipse([56, 32, 72, 48], fill=(210, 205, 190, 255))
        d.rectangle([59, 46, 69, 52], fill=(210, 205, 190, 255))
        d.ellipse([59, 37, 64, 43], fill=(30, 30, 30, 255))
        d.ellipse([64, 37, 69, 43], fill=(30, 30, 30, 255))
    elif emblem == 'crown':
        d.polygon([(50, 50), (50, 36), (57, 43), (64, 30), (71, 43), (78, 36), (78, 50)],
                  fill=GOLD, outline=(120, 80, 20, 255))
    return c


chest('wood', WOOD, WOOD_D, (120, 120, 118)).save(os.path.join(OUT, 'chests', 'chest_wood.png'))
chest('military', (92, 104, 88), (56, 64, 54), (140, 148, 138), emblem='star').save(
    os.path.join(OUT, 'chests', 'chest_military.png'))
chest('science', (74, 96, 118), (44, 60, 78), (150, 170, 190), emblem='atom').save(
    os.path.join(OUT, 'chests', 'chest_science.png'))
chest('gold', (176, 134, 46), (120, 88, 24), (255, 214, 110), emblem='crown').save(
    os.path.join(OUT, 'chests', 'chest_gold.png'))
# чёрный ящик: тёмный + фиолет
c = chest('black', (38, 34, 44), (20, 18, 26), (150, 110, 210), emblem='skull')
d = ImageDraw.Draw(c)
d.rectangle([28, 28, 40, 114], fill=(90, 70, 130))
d.rectangle([88, 28, 100, 114], fill=(90, 70, 130))
c.save(os.path.join(OUT, 'chests', 'chest_black.png'))
print('CHESTS OK')


# ==================== ИКОНКИ НАГРАД 96px ====================
def gold_plate(glyph_fn, rim=GOLD):
    S = 96
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cut = 12
    pts = [(cut, 3), (S - cut, 3), (S - 3, cut), (S - 3, S - cut),
           (S - cut, S - 3), (cut, S - 3), (3, S - cut), (3, cut), (cut, 3)]
    d.polygon(pts, fill=(30, 26, 16, 246))
    d.line(pts, fill=rim + (230,), width=3)
    glyph_fn(d, img)
    a = np.array(img).astype(np.int16)
    n = np.random.default_rng(hash(glyph_fn.__name__) % (1 << 30)).integers(-3, 4, (S, S, 1))
    a[..., :3] = np.clip(a[..., :3] + n, 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def r_rolls_mut(d, img):
    G = (150, 255, 130)
    glow(d, 48, 48, 30, 30, G, 45)
    # свиток крутки
    d.rounded_rectangle([30, 30, 66, 70], radius=4, fill=(70, 96, 60, 255), outline=(40, 60, 34, 255))
    d.ellipse([26, 26, 40, 40], fill=(96, 130, 82, 255))
    d.ellipse([56, 60, 70, 74], fill=(96, 130, 82, 255))
    # силуэт мутанта
    d.ellipse([40, 38, 56, 54], fill=G + (255,))
    d.polygon([(41, 54), (55, 54), (58, 68), (38, 68)], fill=G + (255,))
    d.line([48, 40, 44, 30], fill=G + (255,), width=2)
    d.line([48, 40, 52, 30], fill=G + (255,), width=2)
    # хвостик стрелки (крутка)
    d.polygon([(66, 36), (76, 32), (72, 44)], fill=GOLD + (255,))


def r_rolls_art(d, img):
    C = (120, 210, 255)
    glow(d, 48, 48, 30, 30, C, 45)
    d.rounded_rectangle([30, 30, 66, 70], radius=4, fill=(56, 70, 96, 255), outline=(34, 44, 62, 255))
    d.ellipse([26, 26, 40, 40], fill=(80, 100, 130, 255))
    d.ellipse([56, 60, 70, 74], fill=(80, 100, 130, 255))
    # кристалл
    d.polygon([(48, 32), (60, 46), (48, 68), (36, 46)], fill=C + (255,),
              outline=(200, 240, 255, 255))
    d.line([48, 32, 48, 68], fill=(200, 240, 255, 180), width=2)
    d.polygon([(66, 36), (76, 32), (72, 44)], fill=GOLD + (255,))


def r_bio(d, img):
    G = (140, 220, 90)
    glow(d, 48, 50, 28, 30, G, 50)
    # колба
    d.polygon([(38, 22), (58, 22), (58, 40), (70, 68), (26, 68), (38, 40)],
              fill=(60, 80, 70, 255), outline=(150, 170, 150, 255))
    d.rectangle([36, 16, 60, 24], fill=(150, 170, 150, 255))
    # биомасса с пузырями
    d.polygon([(31, 52), (65, 52), (70, 66), (26, 66)], fill=G + (235,))
    for (bx, by, br) in [(42, 48, 4), (54, 44, 3), (48, 58, 3)]:
        d.ellipse([bx - br, by - br, bx + br, by + br], fill=(190, 255, 150, 255))


def r_frame(d, img):
    P = (150, 200, 255)
    glow(d, 48, 48, 30, 30, P, 40)
    # гекс-рамка
    pts = [(48 + 30 * math.cos(a), 48 + 30 * math.sin(a)) for a in
           [i * math.tau / 6 for i in range(6)]]
    d.polygon(pts, outline=P + (255,), width=6)
    inner = [(48 + 20 * math.cos(a), 48 + 20 * math.sin(a)) for a in
             [i * math.tau / 6 + 0.3 for i in range(6)]]
    d.polygon(inner, outline=GOLD + (255,), width=3)
    # силуэт внутри
    d.ellipse([41, 36, 55, 50], fill=(210, 230, 255, 255))
    d.polygon([(42, 52), (54, 52), (56, 64), (40, 64)], fill=(210, 230, 255, 255))


def r_avatar(d, img):
    P = (210, 160, 255)
    glow(d, 48, 48, 30, 30, P, 40)
    # круг-аватар с силуэтом
    d.ellipse([24, 24, 72, 72], outline=P + (255,), width=5)
    d.ellipse([38, 34, 58, 54], fill=(230, 200, 255, 255))
    d.polygon([(36, 68), (60, 68), (56, 52), (40, 52)], fill=(230, 200, 255, 255))


def r_title(d, img):
    P = (255, 200, 100)
    glow(d, 48, 48, 30, 28, P, 40)
    # лента титула
    d.polygon([(18, 36), (78, 36), (70, 48), (78, 60), (18, 60), (26, 48)],
              fill=(160, 60, 40, 255), outline=(90, 30, 20, 255))
    d.line([22, 42, 74, 42], fill=(255, 210, 150, 200), width=2)
    d.line([22, 54, 74, 54], fill=(255, 210, 150, 160), width=2)
    # звезда титула
    pts = []
    cx, cy, R = 48, 48, 9
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        rr = R if i % 2 == 0 else R * 0.45
        pts.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
    d.polygon(pts, fill=GOLD_L + (255,))


def r_set(d, img):
    P = (255, 224, 130)
    glow(d, 48, 48, 32, 32, P, 50)
    # мини-рамка + мини-аватар + мини-лента вместе
    d.ellipse([22, 20, 54, 52], outline=(200, 170, 255, 255), width=4)
    d.ellipse([32, 28, 44, 42], fill=(230, 200, 255, 255))
    d.polygon([(31, 48), (45, 48), (43, 40), (33, 40)], fill=(230, 200, 255, 255))
    d.polygon([(44, 56), (78, 56), (72, 66), (78, 76), (44, 76), (50, 66)],
              fill=(160, 60, 40, 255), outline=(90, 30, 20, 255))
    d.line([48, 62, 74, 62], fill=(255, 210, 150, 200), width=2)
    # шестерёнка-связка
    d.ellipse([54, 22, 74, 42], outline=GOLD + (255,), width=3)
    for i in range(6):
        ang = i * math.tau / 6
        d.line([64 + 10 * math.cos(ang), 32 + 10 * math.sin(ang),
                64 + 14 * math.cos(ang), 32 + 14 * math.sin(ang)], fill=GOLD + (255,), width=3)


def r_excl(d, img):
    P = (200, 140, 255)
    glow(d, 48, 48, 32, 32, P, 55)
    # сундук эксклюзива
    d.rounded_rectangle([26, 44, 70, 80], radius=5, fill=(84, 60, 110, 255),
                        outline=(48, 32, 66, 255))
    d.rounded_rectangle([28, 26, 68, 52], radius=10, fill=(84, 60, 110, 255),
                        outline=(48, 32, 66, 255))
    d.rectangle([30, 60, 66, 66], fill=(140, 100, 190, 255))
    # корона
    d.polygon([(38, 26), (38, 14), (45, 20), (48, 10), (51, 20), (58, 14), (58, 26)],
              fill=GOLD_L + (255,), outline=(120, 80, 20, 255))


def r_choice(d, img):
    P = (255, 210, 110)
    glow(d, 48, 48, 32, 32, P, 55)
    # сундук со знаком вопроса
    d.rounded_rectangle([26, 42, 70, 80], radius=5, fill=(96, 76, 40, 255),
                        outline=(56, 44, 24, 255))
    d.rounded_rectangle([28, 24, 68, 50], radius=10, fill=(96, 76, 40, 255),
                        outline=(56, 44, 24, 255))
    d.rectangle([30, 58, 66, 64], fill=(150, 120, 60, 255))
    d.ellipse([42, 28, 54, 40], fill=(20, 16, 10, 255), outline=GOLD + (255,))
    # знак ?
    d.arc([41, 30, 55, 42], 200, 340, fill=GOLD_L + (255,), width=3)
    d.line([48, 42, 48, 46], fill=GOLD_L + (255,), width=3)
    d.ellipse([46, 48, 50, 52], fill=GOLD_L + (255,))


REWARDS = {
    'reward_rolls_mut': r_rolls_mut,
    'reward_rolls_art': r_rolls_art,
    'reward_bio': r_bio,
    'reward_frame': r_frame,
    'reward_avatar': r_avatar,
    'reward_title': r_title,
    'reward_set': r_set,
    'reward_excl': r_excl,
    'reward_choice': r_choice,
}
for name, fn in REWARDS.items():
    gold_plate(fn).save(os.path.join(OUT, 'rewards', name + '.png'))
    print('REWARD OK', name)


# ==================== БАННЕР 940x120 ====================
BW, BH = 940, 120
b = Image.new('RGB', (BW, BH))
px = b.load()
for y in range(BH):
    t = y / (BH - 1)
    r = 22 + (46 - 22) * t
    g = 18 + (34 - 18) * t
    bl = 10 + (16 - 10) * t
    for x in range(BW):
        px[x, y] = (int(r), int(g), int(bl))
b = b.convert('RGBA')
d = ImageDraw.Draw(b, 'RGBA')
# мягкая золотая подсветка центра (тонкая, не заливает)
glow_l = Image.new('RGBA', (BW, BH), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow_l)
for i in range(10, 0, -1):
    k = i / 10
    a = int(22 * (1 - k) ** 1.6)
    gd.ellipse([BW // 2 - 260 * k, -40, BW // 2 + 260 * k, BH + 40],
               fill=(232, 178, 58, a))
glow_l = glow_l.filter(ImageFilter.GaussianBlur(30))
b.alpha_composite(glow_l)
# штрих-код сезона слева (10..70) и справа (BW-70..BW-10)
x = 10
while x < 70:
    w2 = int(rng.integers(3, 8))
    d.rectangle([x, 28, x + w2, BH - 28], fill=(232, 178, 58, 180))
    x += w2 + int(rng.integers(4, 9))
x = BW - 70
while x < BW - 10:
    w2 = int(rng.integers(3, 8))
    d.rectangle([x, 28, x + w2, BH - 28], fill=(232, 178, 58, 180))
    x += w2 + int(rng.integers(4, 9))
# эмблема: звезда в медальоне
d.ellipse([80, 34, 116, 70], outline=GOLD + (255,), width=3)
pts = []
cx, cy, R = 98, 52, 12
for i in range(10):
    ang = -math.pi / 2 + i * math.pi / 5
    rr = R if i % 2 == 0 else R * 0.45
    pts.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
d.polygon(pts, fill=GOLD + (255,))
# нити
d.line([14, 5, BW - 14, 5], fill=GOLD + (220,), width=2)
d.line([14, BH - 5, BW - 14, BH - 5], fill=GOLD + (180,), width=2)
b.convert('RGB').save(os.path.join(OUT, 'pass_banner.png'))
print('BANNER OK')
