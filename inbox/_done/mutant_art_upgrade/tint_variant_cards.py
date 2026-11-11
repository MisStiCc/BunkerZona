# -*- coding: utf-8 -*-
# D20-копии: явный тинт карточек видов. База = текущая карточка базы,
# тинт = цвет вида из MutantRoles.NEW_SPECIES (заметно, но не в ноль).
import os

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
CARDS = os.path.join(HERE, 'cards')
OUT = os.path.join(HERE, 'variant_cards')
GRAY = os.path.join(OUT, 'gray')
os.makedirs(GRAY, exist_ok=True)
S = 620

# вид -> (база, тинт NEW_SPECIES, редкость для рамки)
V = {
    'mohovik':  ('flesh',            (0.55, 0.85, 0.45), (122, 168, 96)),
    'tsveten':  ('poltergeist',      (0.85, 0.65, 1.00), (90, 160, 216)),
    'zhivitsa': ('bloodsucker',      (0.50, 0.95, 0.50), (90, 160, 216)),
    'zaveden':  ('controller_mutant',(1.00, 0.80, 0.55), (122, 168, 96)),
    'vikhor':   ('pseudodog',        (0.90, 0.93, 1.00), (122, 168, 96)),
    'shorokh':  ('snork_mutant',     (0.72, 0.74, 0.70), (122, 168, 96)),
    'leden':    ('dog_mutant',       (0.60, 0.85, 1.00), (122, 168, 96)),
    'guden':    ('zombie',           (0.35, 0.38, 0.55), (90, 160, 216)),
}

SRC_CARDS = r'E:\StalkerRevert\StalkerRevert\ui\cards'


def tint_card(base_img, tint, strength=0.72):
    """Тинт: сдвиг оттенка в цвет вида с сохранением светотеней."""
    a = base_img.convert('RGB')
    arr = np.asarray(a).astype(np.float32) / 255.0
    t = np.array(tint, dtype=np.float32)
    t = t / t.max()
    lum = arr @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    lum = lum[..., None]
    # цветная версия = светлоты x тинт, смешиваем с оригиналом
    tinted = np.clip(lum * t[None, None, :] * 1.25, 0, 1)
    out = arr * (1 - strength) + tinted * strength
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))


if __name__ == '__main__':
    for vid, (base, tint, rim) in V.items():
        bp = os.path.join(SRC_CARDS, f'mut_{base}.png')
        img = Image.open(bp)
        w, h = img.size
        card = tint_card(img, tint, strength=0.72).convert('RGBA')
        card = card.resize((S, S), Image.LANCZOS) if card.size != (S, S) else card
        d = ImageDraw.Draw(card)
        d.rectangle([0, 0, S - 1, S - 1], outline=rim + (255,), width=10)
        d.rectangle([10, 10, S - 11, S - 11], outline=(10, 12, 10, 255), width=3)
        card.convert('RGB').save(os.path.join(OUT, f'mut_{vid}.png'))
        # серая: тинт уходит в пепел чуть заметно
        g = tint_card(img, tint, strength=0.25).convert('L').convert('RGB')
        g = Image.merge('RGB', [g.split()[0]] * 3)
        g = g.point(lambda v: int(v * 0.85))
        g.save(os.path.join(GRAY, f'mut_{vid}.png'))
        print('VARIANT OK', vid, '<-', base)
    # лист: база | копия парами, 2 пары в ряд
    cell = 180
    sheet = Image.new('RGB', (cell * 4, cell * 4), (24, 26, 22))
    for i, (vid, (base, _, _)) in enumerate(V.items()):
        row, col = divmod(i, 2)
        bi = Image.open(os.path.join(SRC_CARDS, f'mut_{base}.png')).resize((cell, cell))
        vi = Image.open(os.path.join(OUT, f'mut_{vid}.png')).resize((cell, cell))
        sheet.paste(bi, (col * 2 * cell, row * 2 * cell))
        sheet.paste(vi, (col * 2 * cell + cell, row * 2 * cell))
    sheet.save(os.path.join(OUT, '_review_variants.png'))
    print('SHEET OK')
