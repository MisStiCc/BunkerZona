# -*- coding: utf-8 -*-
# Триада задач 44/45/46: иконки скиллов боссов (48px), призы календаря
# входа (64px), рамка попапа выбора эксклюзива (9-патч) + 2 иконки 96px.
import math
import os

import numpy as np
from PIL import Image, ImageDraw

rng = np.random.default_rng(4445)


def plate(S, glyph_fn, rim, fill=(24, 27, 22)):
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cut = max(8, S // 6)
    pts = [(cut, 3), (S - cut, 3), (S - 3, cut), (S - 3, S - cut),
           (S - cut, S - 3), (cut, S - 3), (3, S - cut), (3, cut), (cut, 3)]
    d.polygon(pts, fill=fill + (246,))
    d.line(pts, fill=rim + (210,), width=3)
    glyph_fn(d, S)
    a = np.array(img).astype(np.int16)
    n = rng.integers(-3, 4, (S, S, 1))
    a[..., :3] = np.clip(a[..., :3] + n, 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def star(d, cx, cy, R, col, rot=0.0):
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + rot + i * math.pi / 5
        rr = R if i % 2 == 0 else R * 0.45
        pts.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
    d.polygon(pts, fill=col)


# ==================== ЗАДАЧА 44: СКИЛЛЫ БОССОВ 48px ====================
OUT44 = r'E:\StalkerRevert\StalkerRevert\inbox\boss_skill_icons'
os.makedirs(OUT44, exist_ok=True)
RIM = (150, 140, 120)


def s_quake(d, S):
    c = S // 2
    # кольца ударной волны + трещины
    for r, a in ((16, 255), (10, 200)):
        d.arc([c - r, c - r, c + r, c + r], 0, 360, fill=(255, 160, 60, a), width=4)
    for ang in range(0, 360, 45):
        x = c + 16 * math.cos(math.radians(ang))
        y = c + 16 * math.sin(math.radians(ang))
        d.line([c, c, x, y], fill=(255, 190, 90, 220), width=3)


def s_blink(d, S):
    c = S // 2
    # туман: полосы + силуэт исчезновения (пунктирный)
    for i in range(3):
        y = c - 10 + i * 10
        d.arc([c - 16, y - 6, c + 16, y + 6], 180, 360, fill=(200, 210, 230, 230 - i * 50), width=4)
    d.ellipse([c - 6, c - 16, c + 6, c - 4], outline=(220, 230, 250, 200), width=3)


def s_dot_zone(d, S):
    c = S // 2
    # лужа с пузырями
    d.ellipse([c - 18, c - 10, c + 18, c + 14], fill=(110, 170, 70, 235),
              outline=(70, 120, 45, 255))
    for (bx, by, br) in [(c - 8, c + 2, 3), (c + 6, c - 2, 4), (c + 1, c + 7, 2)]:
        d.ellipse([bx - br, by - br, bx + br, by + br], fill=(180, 230, 120, 255))


def s_summon(d, S):
    c = S // 2
    # большая фигура + две малые (призыв)
    d.ellipse([c - 6, c - 14, c + 6, c - 2], fill=(220, 140, 255, 255))
    d.polygon([(c - 7, c - 2), (c + 7, c - 2), (c + 9, c + 12), (c - 9, c + 12)],
              fill=(220, 140, 255, 255))
    for sx in (-1, 1):
        x = c + sx * 15
        d.ellipse([x - 4, c - 6, x + 4, c + 2], fill=(160, 100, 200, 255))
        d.polygon([(x - 4, c + 2), (x + 4, c + 2), (x + 5, c + 12), (x - 5, c + 12)],
                  fill=(160, 100, 200, 255))


def s_dash(d, S):
    c = S // 2
    # шеврон рывка со шлейфом
    for i in range(3):
        x = c - 14 + i * 8
        a = 130 + i * 55
        d.line([(x, c - 10), (x + 8, c), (x, c + 10)], fill=(255, 200, 90, a), width=4)
    d.polygon([(c + 6, c - 12), (c + 20, c), (c + 6, c + 12)], fill=(255, 220, 130, 255))


def s_shield(d, S):
    c = S // 2
    d.polygon([(c, c - 17), (c + 15, c - 11), (c + 15, c + 3), (c, c + 17),
               (c - 15, c + 3), (c - 15, c - 11)], fill=(120, 190, 255, 255),
              outline=(190, 230, 255, 255))
    d.line([c, c - 12, c, c + 12], fill=(190, 230, 255, 255), width=3)
    d.line([c - 10, c - 4, c + 10, c - 4], fill=(190, 230, 255, 255), width=3)


def s_regen(d, S):
    c = S // 2
    # крест + листик
    d.rectangle([c - 4, c - 15, c + 4, c + 15], fill=(140, 230, 120, 255))
    d.rectangle([c - 15, c - 4, c + 15, c + 4], fill=(140, 230, 120, 255))
    d.ellipse([c + 2, c - 16, c + 14, c - 6], fill=(90, 180, 90, 255))
    d.line([c + 4, c - 8, c + 12, c - 14], fill=(60, 140, 60, 255), width=2)


def s_vampiric(d, S):
    c = S // 2
    # клыки + капля
    d.polygon([(c - 10, c - 12), (c - 4, c - 12), (c - 7, c + 8)], fill=(240, 235, 220, 255))
    d.polygon([(c + 4, c - 12), (c + 10, c - 12), (c + 7, c + 8)], fill=(240, 235, 220, 255))
    d.line([c - 12, c - 12, c + 12, c - 12], fill=(180, 60, 50, 255), width=3)
    d.ellipse([c - 3, c + 8, c + 5, c + 16], fill=(220, 70, 55, 255))


def s_stun(d, S):
    c = S // 2
    # молния у цели (кольцо-цель)
    d.ellipse([c - 16, c - 16, c + 16, c + 16], outline=(230, 210, 120, 220), width=3)
    d.ellipse([c - 8, c - 8, c + 8, c + 8], outline=(230, 210, 120, 160), width=2)
    d.polygon([(c + 4, c - 16), (c - 6, c + 2), (c - 1, c + 2), (c - 4, c + 16),
               (c + 7, c - 4), (c + 2, c - 4)], fill=(255, 235, 140, 255))


SKILLS = {
    'skill_quake': s_quake, 'skill_blink': s_blink, 'skill_dot_zone': s_dot_zone,
    'skill_summon': s_summon, 'skill_dash': s_dash, 'skill_shield': s_shield,
    'skill_regen': s_regen, 'skill_vampiric': s_vampiric, 'skill_stun_nearest': s_stun,
}
for name, fn in SKILLS.items():
    plate(48, fn, RIM).save(os.path.join(OUT44, name + '.png'))
    print('44 OK', name)


# ==================== ЗАДАЧА 45: ПРИЗЫ КАЛЕНДАРЯ 64px ====================
OUT45 = r'E:\StalkerRevert\StalkerRevert\inbox\login_calendar_icons'
os.makedirs(OUT45, exist_ok=True)
# стиль серий currency: круглые золотые
def coin(S, glyph_fn):
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([2, 2, S - 2, S - 2], fill=(40, 34, 20, 250), outline=GOLD_C, width=3)
    d.ellipse([5, 5, S - 5, S - 5], outline=(232, 178, 58, 120), width=1)
    glyph_fn(d, S)
    a = np.array(img).astype(np.int16)
    n = rng.integers(-2, 3, (S, S, 1))
    a[..., :3] = np.clip(a[..., :3] + n, 0, 255)
    return Image.fromarray(a.astype(np.uint8))


GOLD_C = (232, 178, 58)


def p_biomass(d, S):
    c = S // 2
    d.ellipse([c - 14, c - 12, c + 14, c + 14], fill=(140, 220, 90, 255),
              outline=(90, 150, 60, 255))
    for (bx, by, br) in [(c - 6, c - 4, 3), (c + 5, c + 1, 4), (c - 1, c + 7, 2)]:
        d.ellipse([bx - br, by - br, bx + br, by + br], fill=(200, 255, 150, 255))


def p_rolls_mut(d, S):
    star(d, S // 2, S // 2, 15, (150, 255, 130))


def p_rolls_art(d, S):
    c = S // 2
    d.polygon([(c, c - 15), (c + 11, c - 2), (c, c + 15), (c - 11, c - 2)],
              fill=(120, 210, 255, 255), outline=(200, 240, 255, 255))
    d.line([c, c - 15, c, c + 15], fill=(200, 240, 255, 180), width=2)


def p_super(d, S):
    c = S // 2
    star(d, c - 4, c - 2, 13, (255, 220, 110))
    star(d, c + 8, c + 8, 9, (255, 160, 80))


PRIZES = {
    'prize_biomass': p_biomass, 'prize_rolls_mut': p_rolls_mut,
    'prize_rolls_art': p_rolls_art, 'prize_super_roll': p_super,
}
for name, fn in PRIZES.items():
    coin(64, fn).save(os.path.join(OUT45, name + '.png'))
    print('45 OK', name)


# ==================== ЗАДАЧА 46: РАМКА ВЫБОРА + 2 ИКОНКИ ====================
OUT46 = r'E:\StalkerRevert\StalkerRevert\inbox\excl_choice_art'
os.makedirs(OUT46, exist_ok=True)
# 9-патч 480x320: золото на дереве
fw, fh = 480, 320
f = Image.new('RGBA', (fw, fh), (0, 0, 0, 0))
d = ImageDraw.Draw(f)
d.rounded_rectangle([3, 3, fw - 3, fh - 3], radius=14, fill=(46, 36, 24, 250),
                    outline=(28, 20, 12, 255), width=4)
d.rounded_rectangle([8, 8, fw - 8, fh - 8], radius=11, outline=(232, 178, 58, 255), width=3)
d.rounded_rectangle([13, 13, fw - 13, fh - 13], radius=9, outline=(120, 90, 40, 200), width=1)
# блики верхней кромки
d.line([(30, 10), (fw - 30, 10)], fill=(255, 224, 130, 220), width=2)
# заклёпки
for (bx, by) in [(22, 22), (fw - 22, 22), (22, fh - 22), (fw - 22, fh - 22)]:
    d.ellipse([bx - 4, by - 4, bx + 4, by + 4], fill=(255, 214, 110, 230),
              outline=(100, 70, 30, 255))
f.save(os.path.join(OUT46, 'choice_frame.png'))
print('46 FRAME OK')


def new_mutant_icon(d, S):
    # силуэт мутанта с плюсой
    c = S // 2
    glow_ = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow_)
    gd.ellipse([c - 30, c - 30, c + 30, c + 30], fill=(150, 255, 130, 60))
    glow_ = glow_.filter(ImageFilter.GaussianBlur(6))
    d._image.alpha_composite(glow_)
    d.ellipse([c - 12, c - 26, c + 12, c - 2], fill=(150, 255, 130, 255))
    d.polygon([(c - 14, c - 2), (c + 14, c - 2), (c + 18, c + 26), (c - 18, c + 26)],
              fill=(150, 255, 130, 255))
    # плюс (зелёный щиток)
    d.rounded_rectangle([c + 10, c + 6, c + 34, c + 30], radius=6,
                        fill=(60, 140, 60, 255), outline=(200, 255, 150, 255))
    d.rectangle([c + 20, c + 12, c + 24, c + 24], fill=(230, 255, 220, 255))
    d.rectangle([c + 14, c + 18, c + 30, c + 22], fill=(230, 255, 220, 255))


def repeat_feed_icon(d, S):
    # мешок корма со стрелкой возврата
    c = S // 2
    d.polygon([(c - 16, c - 8), (c + 16, c - 8), (c + 22, c + 24), (c - 22, c + 24)],
              fill=(122, 98, 62, 255), outline=(78, 60, 36, 255))
    d.polygon([(c - 12, c - 8), (c + 12, c - 8), (c + 9, c - 18), (c - 9, c - 18)],
              fill=(96, 76, 46, 255), outline=(78, 60, 36, 255))
    star(d, c, c + 8, 10, (255, 214, 110))
    # стрелка-петля (повтор)
    d.arc([c + 8, c - 30, c + 34, c - 6], 300, 200, fill=(180, 220, 255, 255), width=4)
    d.polygon([(c + 30, c - 16), (c + 38, c - 4), (c + 24, c - 6)], fill=(180, 220, 255, 255))


import PIL.ImageFilter as ImageFilter
for name, fn in (('icon_new_mutant', new_mutant_icon), ('icon_repeat_feed', repeat_feed_icon)):
    img = Image.new('RGBA', (96, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d._image = img
    fn(d, 96)
    img.save(os.path.join(OUT46, name + '.png'))
    print('46 ICON OK', name)
print('TRIADA DONE')
