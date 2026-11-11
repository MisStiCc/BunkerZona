# -*- coding: utf-8 -*-
# «ДАВАЙ ВСЁ» ч.2: арты владельца -> аватарки (16) + бестиарий (16 из 26).
# Аватарка: кроп 62% на зону головы (центр-верх), виньетка, без рамки.
# Бестиарий: полный арт 612px, виньетка, тёмная рамка серии.
import os

from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, 'art')
AV = os.path.join(HERE, 'avatars_art')
CODEX = r'E:\StalkerRevert\StalkerRevert\inbox\_done\codex_bestiary\portraits'
os.makedirs(AV, exist_ok=True)

IDS = ['kremen', 'rzhavnik', 'sporonosets', 'chrevo', 'iskropluy', 'kosar',
       'mayak', 'horovod', 'vagonchik', 'zatvor', 'plakun', 'nastoinik',
       'plevun', 'poluden', 'kostrovik', 'zvonar']


def avatar_from_art(img, s=256):
    """Кроп на голову: существа по центру, глаза в верхней трети."""
    w, h = img.size
    side = int(min(w, h) * 0.62)
    cx, cy = w // 2, int(h * 0.38)
    x0 = max(0, min(w - side, cx - side // 2))
    y0 = max(0, min(h - side, cy - side // 2))
    a = img.crop((x0, y0, x0 + side, y0 + side)).resize((s, s), Image.LANCZOS)
    a = ImageEnhance.Contrast(a).enhance(1.04)
    a = a.convert('RGBA')
    vig = Image.new('L', (s, s), 0)
    dv = ImageDraw.Draw(vig)
    dv.rectangle([0, 0, s, s], fill=60)
    dv.ellipse([-s * 0.3, -s * 0.3, s * 1.3, s * 1.3], fill=0)
    vig = vig.filter(ImageFilter.GaussianBlur(26))
    dark = Image.new('RGBA', (s, s), (0, 0, 0, 255))
    dark.putalpha(vig)
    a.alpha_composite(dark)
    return a


def codex_from_art(img, s=612):
    a = ImageEnhance.Contrast(img.copy()).enhance(1.05)
    w, h = a.size
    side = min(w, h)
    a = a.crop(((w - side) // 2, (h - side) // 2,
                (w + side) // 2, (h + side) // 2)).resize((s, s), Image.LANCZOS)
    a = a.convert('RGBA')
    vig = Image.new('L', (s, s), 0)
    dv = ImageDraw.Draw(vig)
    dv.rectangle([0, 0, s, s], fill=85)
    dv.ellipse([-s * 0.3, -s * 0.3, s * 1.3, s * 1.3], fill=0)
    vig = vig.filter(ImageFilter.GaussianBlur(46))
    dark = Image.new('RGBA', (s, s), (0, 0, 0, 255))
    dark.putalpha(vig)
    a.alpha_composite(dark)
    d = ImageDraw.Draw(a)
    d.rectangle([0, 0, s - 1, s - 1], outline=(12, 12, 10, 255), width=12)
    return a


if __name__ == '__main__':
    for mid in IDS:
        p = os.path.join(ART, mid + '.png')
        if not os.path.exists(p):
            print('MISS', mid)
            continue
        art = Image.open(p).convert('RGB')
        avatar_from_art(art).convert('RGB').save(os.path.join(AV, f'avatar_{mid}.png'))
        # бестиарий: перезапись 3D-портрета артом (только у кого есть арт)
        codex_from_art(art).convert('RGB').save(os.path.join(CODEX, mid + '.png'))
        print('OK', mid)
    # лист аватарок
    cell = 150
    sheet = Image.new('RGB', (cell * 8, cell * 2), (24, 26, 22))
    for i, mid in enumerate(IDS):
        img = Image.open(os.path.join(AV, f'avatar_{mid}.png')).resize((cell, cell))
        sheet.paste(img, ((i % 8) * cell, (i // 8) * cell))
    sheet.save(os.path.join(HERE, '_review_art_avatars.png'))
    print('DONE')
