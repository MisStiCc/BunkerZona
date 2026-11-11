# -*- coding: utf-8 -*-
# Карточки v3: существо вырезается из серого студийного фона и сажается
# на живописную сцену (силуэты, туман, световые лучи) под свою палитру.
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, 'art')
OUT = os.path.join(HERE, 'cards_v3')
GRAY = os.path.join(OUT, 'gray')
os.makedirs(GRAY, exist_ok=True)
S = 620

# сцены: (небо верх, небо низ, туман, силуэты, акцент света)
SCENE = {
    'horovod':    ((36, 26, 52), (16, 12, 26), (110, 80, 150), (12, 9, 20), (190, 140, 255)),
    'kremen':      ((46, 44, 40), (26, 28, 22), (110, 105, 85), (20, 22, 18), (200, 170, 90)),
    'rzhavnik':   ((60, 40, 26), (30, 20, 14), (160, 100, 60), (24, 16, 12), (255, 150, 60)),
    'sporonosets': ((40, 52, 40), (20, 26, 20), (120, 150, 110), (16, 22, 16), (170, 230, 130)),
    'kosar':      ((30, 32, 38), (14, 15, 18), (90, 95, 105), (10, 11, 13), (180, 190, 210)),
    'vagonchik':  ((52, 40, 24), (26, 20, 14), (150, 110, 60), (22, 17, 12), (255, 170, 80)),
    'zatvor':     ((50, 52, 48), (24, 26, 24), (120, 125, 115), (20, 22, 20), (200, 200, 170)),
    'poluden':    ((58, 48, 26), (30, 24, 14), (170, 140, 80), (26, 20, 12), (255, 210, 110)),
}


def needs_bg(img):
    """Плоский светлый студийный фон? (по углам)"""
    a = np.asarray(img.convert('RGB'), dtype=np.float32) / 255.0
    h, w, _ = a.shape
    corners = np.concatenate([a[:40, :40].reshape(-1, 3), a[:40, -40:].reshape(-1, 3),
                              a[-40:, :40].reshape(-1, 3), a[-40:, -40:].reshape(-1, 3)])
    lum = corners.mean(axis=1)
    mx = corners.max(axis=1)
    mn = corners.min(axis=1)
    sat = ((mx - mn) / np.maximum(mx, 1e-4)).mean()
    return sat < 0.10 and lum.mean() > 0.22


def strip_white_frame(img, thresh=235, frac=0.9):
    """Срезает белые/светлые рамки-поля по периметру (артефакт Шедеврума)."""
    a = np.asarray(img.convert('L'), dtype=np.uint8)
    h, w = a.shape

    def band_light(pred):
        return (a > thresh).mean() > frac

    t = 0
    while t < h // 3 and (a[t] > thresh).mean() > frac:
        t += 1
    b = h - 1
    while b > h * 2 // 3 and (a[b] > thresh).mean() > frac:
        b -= 1
    l = 0
    while l < w // 3 and (a[:, l] > thresh).mean() > frac:
        l += 1
    r = w - 1
    while r > w * 2 // 3 and (a[:, r] > thresh).mean() > frac:
        r -= 1
    if t > 4 or l > 4 or (h - 1 - b) > 4 or (w - 1 - r) > 4:
        img = img.crop((l, t, r + 1, b + 1))
    return img


def extract(img):
    """Маска существа: расстояние от цвета углов + светлота."""
    img = strip_white_frame(img)
    a = np.asarray(img.convert('RGB'), dtype=np.float32) / 255.0
    h, w, _ = a.shape
    corners = np.concatenate([a[:30, :30].reshape(-1, 3), a[:30, -30:].reshape(-1, 3),
                              a[-30:, :30].reshape(-1, 3), a[-30:, -30:].reshape(-1, 3)])
    # фон-градиент: цвет сверху/снизу кадра -> интерполяция по строкам
    top_c = np.median(a[:12].reshape(-1, 3), axis=0)
    bot_c = np.median(a[-12:].reshape(-1, 3), axis=0)
    yy = np.linspace(0, 1, a.shape[0])[:, None, None]
    bg_v = top_c[None, None, :] * (1 - yy) + bot_c[None, None, :] * yy
    dist_v = np.sqrt(((a - bg_v) ** 2).sum(axis=2))
    pil_blur = img.convert('RGB').filter(ImageFilter.GaussianBlur(24))
    b = np.asarray(pil_blur, dtype=np.float32) / 255.0
    dist_l = np.sqrt(((a - b) ** 2).sum(axis=2))
    dist = np.maximum(dist_v, dist_l * 0.8)
    mask = np.clip((dist - 0.07) / 0.12, 0, 1)
    mimg = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
    mimg = mimg.filter(ImageFilter.GaussianBlur(2.2))
    rgba = img.convert('RGBA')
    rgba.putalpha(mimg)
    return rgba


def paint_scene(name, spec, size):
    top, bot, fogc, silc, light = spec
    w = h = size * 2
    img = Image.new('RGB', (w, h))
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        r = top[0] + (bot[0] - top[0]) * t
        g = top[1] + (bot[1] - top[1]) * t
        b = top[2] + (bot[2] - top[2]) * t
        for x in range(w):
            px[x, y] = (int(r), int(g), int(b))
    d = ImageDraw.Draw(img, 'RGBA')
    rng = np.random.default_rng(hash(name) % (1 << 30))
    # дальние силуэты (деревья/руины) — 2 слоя
    for layer, (alpha, scale, ybase) in enumerate(((90, 1.0, 0.72), (140, 0.7, 0.82))):
        x = -20
        while x < w:
            tw = int(rng.integers(30, 90) * scale)
            th = int(rng.integers(h * 0.18, h * 0.42) * scale)
            kind = rng.integers(0, 3)
            xa = x + tw // 2
            if kind == 0:  # ель
                d.polygon([(x, ybase * h), (xa, ybase * h - th), (x + tw, ybase * h)],
                          fill=(*silc, alpha))
            elif kind == 1:  # ствол
                d.rectangle([x + tw // 3, ybase * h - th, x + tw - tw // 3, ybase * h],
                            fill=(*silc, alpha))
            else:  # руина
                d.rectangle([x, ybase * h - th // 2, x + tw, ybase * h], fill=(*silc, alpha))
                d.rectangle([x + tw // 4, ybase * h - th, x + tw - tw // 4, ybase * h - th // 2],
                            fill=(*silc, alpha))
            x += tw + int(rng.integers(10, 50))
    img = img.filter(ImageFilter.GaussianBlur(2))
    # световой луч из-за существа
    glow = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for i in range(16, 0, -1):
        k = i / 16
        a = int(70 * (1 - k) ** 1.4)
        gd.ellipse([w // 2 - 500 * k, h * 0.25 - 320 * k, w // 2 + 500 * k, h * 0.95 + 200 * k],
                   fill=(*light, a))
    glow = glow.filter(ImageFilter.GaussianBlur(60))
    img.paste(Image.alpha_composite(img.convert('RGBA'), glow).convert('RGB'), (0, 0))
    # полосы тумана
    fog = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fog)
    for i in range(5):
        y = int(h * (0.55 + 0.09 * i))
        fh = int(rng.integers(30, 80))
        fd.ellipse([int(rng.integers(-200, 200)), y, w + int(rng.integers(-200, 200)), y + fh],
                   fill=(*fogc, 34))
    fog = fog.filter(ImageFilter.GaussianBlur(40))
    img.paste(Image.alpha_composite(img.convert('RGBA'), fog).convert('RGB'), (0, 0))
    return img.resize((size, size), Image.LANCZOS)


def recolor_night(img, spec, name, size):
    """Без вырезания: серый фон перекрашивается в ночную сцену по светотеням,
    туманные силуэты по краям. Для существ в серых плащах (Косарь)."""
    top, bot, fogc, silc, light = spec
    a = np.asarray(img.convert('RGB'), dtype=np.float32) / 255.0
    lum = a @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    sat = a.max(axis=2) - a.min(axis=2)
    # целевые цвета сцены: тени=top, света=light
    t = np.array(top, dtype=np.float32) / 255.0
    lt = np.array(light, dtype=np.float32) / 255.0
    yy = np.linspace(0, 1, a.shape[0])[:, None]
    grad = t[None, None, :] * (1 - yy[..., None]) + lt[None, None, :] * (yy[..., None] * 0.45 + 0.2)
    graded = np.clip(lum[..., None] * grad * 1.5, 0, 1)
    m = np.clip((0.30 - sat) / 0.30, 0, 1)[..., None]  # серые -> сцена
    out = a * (1 - m * 0.8) + graded * (m * 0.8)
    img2 = Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).resize((size, size), Image.LANCZOS)
    img2 = img2.convert('RGBA')
    # туманные силуэты по нижним углам
    d = ImageDraw.Draw(img2, 'RGBA')
    rng = np.random.default_rng(9)
    for i in range(6):
        x = int(rng.integers(-30, size))
        tw2 = int(rng.integers(60, 150))
        th2 = int(rng.integers(90, 190))
        al = int(rng.integers(60, 110))
        if x < size // 2:
            d.polygon([(x, size), (x + tw2 // 2, size - th2), (x + tw2, size)], fill=(*silc, al))
        else:
            d.polygon([(x, size), (x + tw2 // 2, size - th2), (x + tw2, size)], fill=(*silc, al))
    fl = Image.new('RGBA', img2.size, (0, 0, 0, 0))
    fd = ImageDraw.Draw(fl)
    for i in range(3):
        y = int(size * (0.6 + 0.12 * i))
        fd.ellipse([-80, y, size + 80, y + 50], fill=(*fogc, 40))
    fl = fl.filter(ImageFilter.GaussianBlur(30))
    img2.alpha_composite(fl)
    # виньетка + рамка
    vig = Image.new('L', (size, size), 0)
    dv = ImageDraw.Draw(vig)
    dv.rectangle([0, 0, size, size], fill=80)
    dv.ellipse([-size * 0.3, -size * 0.3, size * 1.3, size * 1.3], fill=0)
    vig = vig.filter(ImageFilter.GaussianBlur(44))
    dark = Image.new('RGBA', (size, size), (0, 0, 0, 255))
    dark.putalpha(vig)
    img2.alpha_composite(dark)
    from upgrade_cards_art import RARITY
    rim = RARITY[name]
    d2 = ImageDraw.Draw(img2)
    d2.rectangle([0, 0, size - 1, size - 1], outline=rim + (255,), width=10)
    d2.rectangle([10, 10, size - 11, size - 11], outline=(10, 12, 10, 255), width=3)
    img2.convert('RGB').save(os.path.join(OUT, name + '.png'))
    from PIL import ImageOps, ImageEnhance
    g = ImageEnhance.Brightness(ImageOps.grayscale(img2.convert('RGB'))).enhance(0.85)
    g.save(os.path.join(GRAY, name + '.png'))
    print('V3 NIGHT OK', name)


def compose(name, spec):
    src = Image.open(os.path.join(ART, name + '.png')).convert('RGB')
    if not needs_bg(src):
        print('SKIP (уже сцена)', name)
        return False
    if name == 'kosar':
        recolor_night(src, spec, name, S)
        return True
    subj = extract(src)
    # существо занимает ~88% высоты, прижато к низу
    target_h = int(S * 0.88)
    k = target_h / subj.height
    subj = subj.resize((int(subj.width * k), target_h), Image.LANCZOS)
    scene = paint_scene(name, spec, S)
    scene = scene.convert('RGBA')
    # тень под ногами
    sh = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    ew = int(subj.width * 0.42)
    sd.ellipse([S // 2 - ew, S - 46, S // 2 + ew, S - 16], fill=(0, 0, 0, 150))
    sh = sh.filter(ImageFilter.GaussianBlur(10))
    scene.alpha_composite(sh)
    scene.alpha_composite(subj, (S // 2 - subj.width // 2, S - subj.height - 6))
    # виньетка + рамка
    vig = Image.new('L', (S, S), 0)
    dv = ImageDraw.Draw(vig)
    dv.rectangle([0, 0, S, S], fill=80)
    dv.ellipse([-S * 0.3, -S * 0.3, S * 1.3, S * 1.3], fill=0)
    vig = vig.filter(ImageFilter.GaussianBlur(44))
    dark = Image.new('RGBA', (S, S), (0, 0, 0, 255))
    dark.putalpha(vig)
    scene.alpha_composite(dark)
    from upgrade_cards_art import RARITY
    rim = RARITY[name]
    d = ImageDraw.Draw(scene)
    d.rectangle([0, 0, S - 1, S - 1], outline=rim + (255,), width=10)
    d.rectangle([10, 10, S - 11, S - 11], outline=(10, 12, 10, 255), width=3)
    scene.convert('RGB').save(os.path.join(OUT, name + '.png'))
    from PIL import ImageOps, ImageEnhance
    g = ImageEnhance.Brightness(ImageOps.grayscale(scene.convert('RGB'))).enhance(0.85)
    g.save(os.path.join(GRAY, name + '.png'))
    print('V3 OK', name)
    return True


if __name__ == '__main__':
    done = []
    for name in SCENE:
        try:
            if compose(name, SCENE[name]):
                done.append(name)
        except Exception as e:
            print('FAIL', name, e)
    # лист
    cell = 220
    cols = 4
    rows = (len(done) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * cell, rows * cell), (24, 26, 22))
    for i, n in enumerate(done):
        img = Image.open(os.path.join(OUT, n + '.png')).resize((cell, cell))
        sheet.paste(img, ((i % cols) * cell, (i // cols) * cell))
    sheet.save(os.path.join(OUT, '_review_v3.png'))
    print('DONE', len(done))
