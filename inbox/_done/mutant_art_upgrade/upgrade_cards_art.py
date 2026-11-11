# -*- coding: utf-8 -*-
# АРТ-АПГРЕЙД КАРТОЧЕК: исходники Шедеврума (inbox/картинки) -> карточки
# всех 16 мутантов (обе волны). Арт полный кадр + виньетка + рамка редкости,
# серые версии. Запуск: python upgrade_cards_art.py (после починки шелла).
import os

from PIL import Image, ImageDraw, ImageFilter, ImageOps, ImageEnhance

SRC = r'E:\StalkerRevert\StalkerRevert\inbox\картинки'
HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, 'art')
CARDS = os.path.join(HERE, 'cards')
GRAY = os.path.join(CARDS, 'gray')
os.makedirs(ART, exist_ok=True)
os.makedirs(GRAY, exist_ok=True)
S = 620

MAP = {
    # 04.11 — волна 2 (по хронологии скринов)
    '2026-11-04_00-34-33.png': 'kremen',      # черепаха с бараньими рогами
    '2026-11-04_00-42-23.png': 'rzhavnik',    # ржавый краб
    '2026-11-04_00-51-26.png': 'iskropluy',   # электроугорь
    '2026-11-04_00-58-58.png': 'kosar',       # жнец с клинками
    '2026-11-04_01-21-26.png': 'chrevo',      # розовый курган-спрутик
    '2026-11-04_01-36-32.png': 'mayak',       # каменный великан, свет в груди
    # 08.11 — волна 3
    '2026-11-08_12-00-01.png': 'vagonchik',   # бытовка с тёплыми окнами
    '2026-11-08_12-04-42.png': 'zatvor',      # мшистый голем со щитом
    '2026-11-08_12-21-31.png': 'plakun',      # светящаяся ива
    '2026-11-08_12-44-27.png': 'nastoinik',   # медный самовар с паром
    '2026-11-08_12-54-06.png': 'plevun',      # изумрудная жаба
    '2026-11-08_13-09-27.png': 'poluden',     # маска в лучах с копьём
    '2026-11-08_13-21-08.png': 'kostrovik',   # огненный баран на костре
    '2026-11-09_18-38-01.png': 'zvonar',      # колокол с глазом
    'Meshy_AI_06efc90147b12a608b2e51fde415f20468658898470eca5e89c20e904b2be989.png': 'sporonosets',  # гриб-хранитель
    'Meshy_AI_Ghostly Figures Ritual.png': 'horovod',  # три призрака
}
RARITY = {
    'kremen': (122, 168, 96), 'rzhavnik': (90, 160, 216),
    'sporonosets': (122, 168, 96), 'chrevo': (176, 96, 216),
    'iskropluy': (90, 160, 216), 'kosar': (232, 178, 58),
    'mayak': (122, 168, 96), 'horovod': (232, 178, 58),
    'vagonchik': (176, 96, 216), 'zatvor': (90, 160, 216),
    'plakun': (90, 160, 216), 'nastoinik': (176, 96, 216),
    'plevun': (176, 96, 216), 'poluden': (232, 178, 58),
    'kostrovik': (90, 160, 216), 'zvonar': (122, 168, 96),
}


def center_crop(img, size):
    """Квадратный центр-кроп (арт 1:1 почти всегда уже квадрат)."""
    w, h = img.size
    side = min(w, h)
    return img.crop(((w - side) // 2, (h - side) // 2,
                     (w + side) // 2, (h + side) // 2)).resize((size, size), Image.LANCZOS)


if __name__ == '__main__':
    for f, mid in MAP.items():
        p = os.path.join(SRC, f)
        if not os.path.exists(p):
            print('MISS', f)
            continue
        art = Image.open(p).convert('RGB')
        art.save(os.path.join(ART, mid + '.png'))
        card = ImageEnhance.Contrast(center_crop(art, S)).enhance(1.06)
        card = ImageEnhance.Color(card).enhance(1.08)
        card = card.convert('RGBA')
        # мягкая виньетка (арт самодостаточен — только глубина)
        vig = Image.new('L', (S, S), 0)
        dv = ImageDraw.Draw(vig)
        dv.rectangle([0, 0, S, S], fill=80)
        dv.ellipse([-S * 0.32, -S * 0.32, S * 1.32, S * 1.32], fill=0)
        vig = vig.filter(ImageFilter.GaussianBlur(44))
        dark = Image.new('RGBA', (S, S), (0, 0, 0, 255))
        dark.putalpha(vig)
        card.alpha_composite(dark)
        # рамка редкости серии
        rim = RARITY[mid]
        d = ImageDraw.Draw(card)
        d.rectangle([0, 0, S - 1, S - 1], outline=rim + (255,), width=10)
        d.rectangle([10, 10, S - 11, S - 11], outline=(10, 12, 10, 255), width=3)
        card.convert('RGB').save(os.path.join(CARDS, mid + '.png'))
        gr = ImageEnhance.Brightness(ImageOps.grayscale(card.convert('RGB'))).enhance(0.85)
        gr.save(os.path.join(GRAY, mid + '.png'))
        print('CARD ART OK', mid)
    # контактный лист
    files = sorted(os.listdir(CARDS))
    files = [f for f in files if f.endswith('.png')][:16]
    cell = 200
    sheet = Image.new('RGB', (cell * 4, cell * 4), (24, 26, 22))
    for i, f in enumerate(files):
        img = Image.open(os.path.join(CARDS, f)).resize((cell, cell))
        sheet.paste(img, ((i % 4) * cell, (i // 4) * cell))
    sheet.save(os.path.join(HERE, '_review_art_cards.png'))
    print('SHEET OK')
