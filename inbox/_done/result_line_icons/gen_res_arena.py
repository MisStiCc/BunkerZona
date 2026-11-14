# -*- coding: utf-8 -*-
# ЗАДАЧА 48: 5 иконок итогов забега 64px. ЗАДАЧА 49: 10 аватарок
# соперников арены 128px (архетипы по списку основного).
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT48 = r'E:\StalkerRevert\StalkerRevert\inbox\result_line_icons'
OUT49 = r'E:\StalkerRevert\StalkerRevert\inbox\arena_rival_avatars'
os.makedirs(OUT48, exist_ok=True)
os.makedirs(OUT49, exist_ok=True)
rng = np.random.default_rng(4849)


def icon64(glyph_fn, rim=(150, 140, 120)):
    S = 64
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cut = 10
    pts = [(cut, 3), (S - cut, 3), (S - 3, cut), (S - 3, S - cut),
           (S - cut, S - 3), (cut, S - 3), (3, S - cut), (3, cut), (cut, 3)]
    d.polygon(pts, fill=(24, 27, 22, 246))
    d.line(pts, fill=rim + (210,), width=3)
    glyph_fn(d, S)
    a = np.array(img).astype(np.int16)
    n = rng.integers(-3, 4, (S, S, 1))
    a[..., :3] = np.clip(a[..., :3] + n, 0, 255)
    return Image.fromarray(a.astype(np.uint8))


# ---- 48: итоги ----
def i_runs(d, S):
    c = S // 2
    # дверь забега
    d.rectangle([c - 12, c - 20, c + 12, c + 22], outline=(210, 205, 185, 255), width=4)
    d.ellipse([c + 4, c - 2, c + 10, c + 4], fill=(255, 214, 110, 255))
    d.line([(c - 18, c + 22), (c + 18, c + 22)], fill=(210, 205, 185, 255), width=3)


def i_wins(d, S):
    c = S // 2
    # звезда на щите
    d.polygon([(c, c - 20), (c + 16, c - 13), (c + 16, c + 4), (c, c + 21),
               (c - 16, c + 4), (c - 16, c - 13)], fill=(96, 130, 82, 255),
              outline=(150, 190, 120, 255))
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        rr = 12 if i % 2 == 0 else 5.5
        pts.append((c + rr * math.cos(ang), c - 1 + rr * math.sin(ang)))
    d.polygon(pts, fill=(255, 214, 110, 255))


def i_waves(d, S):
    c = S // 2
    # зубцы волн
    for i in range(3):
        y = c - 12 + i * 12
        d.line([(c - 18, y), (c - 8, y - 7), (c - 2, y)], fill=(120, 200, 255, 255 - i * 40), width=4)
        d.line([(c - 2, y), (c + 6, y - 7), (c + 18, y)], fill=(120, 200, 255, 255 - i * 40), width=4)


def i_stalkers(d, S):
    c = S // 2
    # силуэт сталкера с винтовкой
    d.ellipse([c - 6, c - 20, c + 6, c - 8], fill=(200, 195, 175, 255))
    d.polygon([(c - 9, c - 8), (c + 9, c - 8), (c + 12, c + 20), (c - 12, c + 20)],
              fill=(140, 135, 118, 255))
    d.line([(c - 16, c - 6), (c + 16, c - 12)], fill=(110, 105, 92, 255), width=4)


def i_artifacts(d, S):
    c = S // 2
    # кристалл со свечением
    d.polygon([(c, c - 20), (c + 13, c - 4), (c, c + 20), (c - 13, c - 4)],
              fill=(120, 210, 255, 255), outline=(200, 240, 255, 255))
    d.line([c, c - 20, c, c + 20], fill=(200, 240, 255, 200), width=2)


RES = {'res_runs': i_runs, 'res_wins': i_wins, 'res_waves': i_waves,
       'res_stalkers': i_stalkers, 'res_artifacts': i_artifacts}
for name, fn in RES.items():
    icon64(fn).save(os.path.join(OUT48, name + '.png'))
    print('48 OK', name)


# ---- 49: аватарки соперников 128px ----
def avatar_base(bg):
    img = Image.new('RGBA', (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([2, 2, 126, 126], radius=12, fill=bg + (255,),
                        outline=(20, 22, 20, 255), width=3)
    return img, d


def hood(d, col, shadow=True):
    d.polygon([(24, 118), (30, 52), (46, 30), (64, 22), (82, 30), (98, 52), (104, 118)],
              fill=col)
    # тень под капюшоном
    d.ellipse([42, 48, 86, 86], fill=(10, 10, 14, 255) if shadow else col)


def gasmask(d, glass):
    d.ellipse([44, 52, 84, 92], fill=(70, 78, 70, 255), outline=(40, 46, 40, 255))
    d.ellipse([52, 60, 66, 74], fill=glass + (255,))
    d.ellipse([66, 60, 80, 74], fill=glass + (255,))
    d.rounded_rectangle([56, 84, 72, 104], radius=4, fill=(50, 56, 50, 255),
                        outline=(40, 46, 40, 255))


def scar(d):
    d.line([70, 30, 62, 58], fill=(180, 60, 50, 255), width=3)
    for y in (36, 44, 52):
        d.line([64 + (y - 30) * -0.15, y, 72 + (y - 30) * -0.15, y],
               fill=(180, 60, 50, 255), width=2)


def scope(d):
    d.ellipse([50, 54, 78, 82], outline=(40, 46, 40, 255), width=4)
    d.ellipse([58, 62, 70, 74], fill=(255, 120, 60, 255))
    d.line([54, 68, 42, 68], fill=(40, 46, 40, 255), width=3)



def shtyr_painter(d):
    d.polygon([(40, 118), (44, 48), (56, 30), (72, 30), (84, 48), (88, 118)],
              fill=(52, 58, 66, 255))
    for i, h in enumerate((18, 24, 28, 24, 18)):
        d.rectangle([52 + i * 5, 42 - h, 57 + i * 5, 42], fill=(200, 80, 50, 255))
    d.ellipse([48, 54, 62, 70], fill=(214, 186, 158, 255))
    d.ellipse([66, 54, 80, 70], fill=(214, 186, 158, 255))
    d.ellipse([54, 58, 58, 66], fill=(20, 20, 20, 255))
    d.ellipse([70, 58, 74, 66], fill=(20, 20, 20, 255))
    d.line([58, 80, 70, 80], fill=(120, 70, 60, 255), width=2)
    d.line([62, 70, 62, 76], fill=(120, 70, 60, 255), width=2)


def _p_mecheny(d):
    hood(d, (70, 62, 52)); scar(d)
    d.ellipse([48, 56, 62, 70], fill=(230, 220, 200, 255))
    d.ellipse([70, 56, 84, 70], fill=(230, 220, 200, 255))
    d.ellipse([54, 60, 58, 66], fill=(20, 20, 20, 255))
    d.ellipse([74, 60, 78, 66], fill=(20, 20, 20, 255))


def _p_strelok(d):
    hood(d, (52, 66, 70)); scope(d)


def _p_volk(d):
    d.polygon([(24, 118), (36, 60), (50, 40), (64, 34), (78, 40), (92, 60), (104, 118)],
              fill=(96, 90, 82, 255))
    d.polygon([(44, 44), (56, 30), (58, 48)], fill=(96, 90, 82, 255))
    d.polygon([(84, 44), (72, 30), (70, 48)], fill=(96, 90, 82, 255))
    d.ellipse([50, 56, 64, 70], fill=(230, 220, 200, 255))
    d.ellipse([64, 56, 78, 70], fill=(230, 220, 200, 255))
    d.ellipse([54, 60, 60, 66], fill=(255, 180, 60, 255))
    d.ellipse([68, 60, 74, 66], fill=(255, 180, 60, 255))
    d.polygon([(56, 78), (72, 78), (64, 92)], fill=(20, 18, 16, 255))


def _p_prizrak(d):
    hood(d, (60, 70, 96), shadow=False)
    d.ellipse([46, 52, 82, 88], fill=(12, 14, 22, 255))
    d.ellipse([52, 62, 62, 72], fill=(140, 200, 255, 255))
    d.ellipse([66, 62, 76, 72], fill=(140, 200, 255, 255))


def _p_luchnik(d):
    hood(d, (66, 72, 52))
    d.ellipse([48, 56, 62, 70], fill=(220, 205, 180, 255))
    d.ellipse([70, 56, 84, 70], fill=(220, 205, 180, 255))
    d.ellipse([54, 60, 58, 66], fill=(20, 20, 20, 255))
    d.ellipse([74, 60, 78, 66], fill=(20, 20, 20, 255))
    d.arc([30, 34, 54, 94], 250, 110, fill=(140, 100, 60, 255), width=4)
    d.line([42, 36, 42, 92], fill=(220, 210, 190, 255), width=2)


def _p_klyk(d):
    d.polygon([(24, 118), (36, 60), (50, 40), (64, 34), (78, 40), (92, 60), (104, 118)],
              fill=(120, 80, 70, 255))
    d.ellipse([50, 56, 64, 70], fill=(230, 220, 200, 255))
    d.ellipse([64, 56, 78, 70], fill=(230, 220, 200, 255))
    d.ellipse([54, 60, 60, 66], fill=(200, 60, 40, 255))
    d.ellipse([68, 60, 74, 66], fill=(200, 60, 40, 255))
    d.polygon([(52, 80), (76, 80), (64, 98)], fill=(240, 232, 214, 255))


def _p_degtyarev(d):
    hood(d, (86, 70, 48))
    d.ellipse([46, 54, 82, 90], fill=(210, 190, 160, 255))
    d.ellipse([52, 62, 62, 72], fill=(20, 20, 20, 255))
    d.ellipse([66, 62, 76, 72], fill=(20, 20, 20, 255))
    d.line([48, 66, 42, 62], fill=(60, 50, 36, 255), width=3)
    d.line([80, 66, 86, 62], fill=(60, 50, 36, 255), width=3)
    d.rectangle([44, 84, 84, 92], fill=(60, 50, 36, 255))


def _p_barmen(d):
    d.polygon([(24, 118), (32, 56), (46, 38), (82, 38), (96, 56), (104, 118)],
              fill=(70, 50, 58, 255))
    d.ellipse([46, 50, 82, 88], fill=(214, 186, 158, 255))
    d.ellipse([52, 60, 62, 70], fill=(20, 20, 20, 255))
    d.ellipse([66, 60, 76, 70], fill=(20, 20, 20, 255))
    d.arc([52, 74, 76, 94], 0, 180, fill=(90, 60, 50, 255), width=3)
    d.rectangle([40, 42, 88, 50], fill=(30, 24, 26, 255))


def _p_shtyr(d):
    d.polygon([(40, 118), (44, 48), (56, 30), (72, 30), (84, 48), (88, 118)],
              fill=(52, 58, 66, 255))
    for i, h in enumerate((18, 24, 28, 24, 18)):
        d.rectangle([52 + i * 5, 42 - h, 57 + i * 5, 42], fill=(200, 80, 50, 255))
    d.ellipse([48, 54, 62, 70], fill=(214, 186, 158, 255))
    d.ellipse([66, 54, 80, 70], fill=(214, 186, 158, 255))
    d.ellipse([54, 58, 58, 66], fill=(20, 20, 20, 255))
    d.ellipse([70, 58, 74, 66], fill=(20, 20, 20, 255))
    d.line([58, 80, 70, 80], fill=(120, 70, 60, 255), width=2)
    d.line([62, 70, 62, 76], fill=(120, 70, 60, 255), width=2)


def _p_storozh(d):
    hood(d, (58, 68, 62))
    d.ellipse([46, 52, 82, 88], fill=(16, 20, 18, 255))
    d.rectangle([88, 44, 98, 72], outline=(120, 120, 110, 255), width=3)
    d.ellipse([90, 50, 96, 66], fill=(255, 214, 110, 255))
    d.line([93, 72, 93, 84], fill=(120, 120, 110, 255), width=3)
    d.ellipse([52, 60, 62, 70], fill=(255, 214, 110, 255))
    d.ellipse([66, 60, 76, 70], fill=(255, 214, 110, 255))


RIVALS = [
    ('mecheny', (44, 40, 36), _p_mecheny),
    ('strelok', (36, 44, 48), _p_strelok),
    ('volk', (40, 38, 34), _p_volk),
    ('prizrak', (26, 30, 42), _p_prizrak),
    ('luchnik', (40, 44, 36), _p_luchnik),
    ('klyk', (48, 36, 34), _p_klyk),
    ('degtyarev', (50, 42, 30), _p_degtyarev),
    ('barmen', (48, 34, 40), _p_barmen),
    ('shtyr', (36, 40, 44), _p_shtyr),
    ('storozh', (34, 42, 40), _p_storozh),
]
for name, bg, painter in RIVALS:
    img, d = avatar_base(bg)
    painter(d)
    a = np.array(img).astype(np.int16)
    n = rng.integers(-2, 3, (128, 128, 1))
    a[..., :3] = np.clip(a[..., :3] + n, 0, 255)
    Image.fromarray(a.astype(np.uint8)).save(os.path.join(OUT49, f'rival_{name}.png'))
    print('49 OK', name)
print('TRIADA DONE')
