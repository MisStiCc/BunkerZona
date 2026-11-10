# -*- coding: utf-8 -*-
# HUD-иконки волны 3 (96px, стиль ability_icons з.23): глифы 8 новых видов.
import math
import os
import sys

sys.path.insert(0, r'E:\StalkerRevert\StalkerRevert\inbox\_done\ability_icons')
import gen_ability_icons as G

OUT = r'E:\StalkerRevert\StalkerRevert\inbox\mutant_wave3\hud_icons'
os.makedirs(OUT, exist_ok=True)
C = G.C


def vagonchik(d, img):
    G.glow(d, C, 50, 32, (255, 190, 90), 50)
    # бытовка-корпус
    d.rounded_rectangle([C - 28, 30, C + 28, 66], radius=5, fill=(96, 88, 66, 255),
                        outline=(56, 52, 38, 255))
    # крыша + труба с дымком
    d.polygon([(C - 32, 30), (C, 14), (C + 32, 30)], fill=(120, 108, 76, 255),
              outline=(56, 52, 38, 255))
    d.rectangle([C + 10, 6, C + 18, 18], fill=(84, 60, 40, 255))
    for (dx, dy, r) in [(16, 4, 4), (22, 0, 3)]:
        d.ellipse([C + dx - r, dy, C + dx + r, dy + 2 * r], fill=(200, 200, 190, 120))
    # окно-глаз
    d.rectangle([C - 9, 40, C + 9, 56], fill=(255, 200, 100, 255),
                outline=(120, 80, 30, 255))
    d.line([C, 40, C, 56], fill=(120, 80, 30, 255), width=2)
    # лапы
    for dx in (-20, 20):
        d.rectangle([C + dx - 4, 66, C + dx + 4, 78], fill=(60, 56, 42, 255))
        d.rectangle([C + dx - 7, 76, C + dx + 7, 82], fill=(90, 84, 62, 255))


def zatvor(d, img):
    G.glow(d, C, 50, 32, (140, 145, 140), 40)
    # бетонный корпус
    d.polygon([(C - 22, 24), (C + 22, 24), (C + 18, 70), (C - 18, 70)],
              fill=(128, 130, 122, 255), outline=(76, 78, 72, 255))
    # глаз-линза
    G.eye(d, C, 42, 8, (255, 190, 90))
    # арматура
    for (x0, y0) in [(-26, 30), (26, 34), (-24, 58), (25, 60)]:
        d.line([C + x0, y0, C + x0 * 1.25, y0 + 14], fill=(170, 120, 70, 255), width=2)
    # плита-щит перед собой
    d.rounded_rectangle([C - 34, 40, C - 14, 80], radius=3, fill=(110, 112, 104, 255),
                        outline=(66, 68, 62, 255))
    d.line([C - 30, 44, C - 30, 76], fill=(80, 82, 76, 255), width=2)
    d.line([C - 18, 44, C - 18, 76], fill=(80, 82, 76, 255), width=2)
    # ноги-колонны
    for dx in (-12, 12):
        d.rectangle([C + dx - 5, 70, C + dx + 5, 80], fill=(104, 106, 98, 255))


def plakun(d, img):
    G.glow(d, C, 44, 34, (126, 200, 80), 55)
    # крона-плакучая
    d.ellipse([C - 28, 14, C + 28, 50], fill=(70, 120, 54, 255), outline=(40, 74, 32, 255))
    # лицо на стволе
    G.eye(d, C - 7, 56, 3.5, (190, 255, 140))
    G.eye(d, C + 7, 56, 3.5, (190, 255, 140))
    d.arc([C - 7, 58, C + 7, 68], 20, 160, fill=(190, 255, 140, 220), width=2)
    # свисающие лозы-капельницы
    for (x0, ln) in [(-24, 30), (-14, 38), (14, 36), (24, 28)]:
        d.line([C + x0, 34, C + x0, 34 + ln], fill=(110, 190, 80, 220), width=3)
        d.ellipse([C + x0 - 3, 34 + ln, C + x0 + 3, 40 + ln], fill=(200, 255, 150, 255))
    # корни-ноги
    d.line([C, 66, C - 10, 80], fill=(100, 80, 50, 255), width=4)
    d.line([C, 66, C + 10, 80], fill=(100, 80, 50, 255), width=4)


def nastoinik(d, img):
    G.glow(d, C, 48, 32, (190, 150, 90), 50)
    # латунное тело-самовар
    d.ellipse([C - 22, 32, C + 22, 76], fill=(176, 130, 70, 255), outline=(110, 78, 40, 255))
    d.ellipse([C - 16, 36, C + 16, 48], fill=(220, 180, 110, 255))
    # труба + пар
    d.rectangle([C - 5, 12, C + 5, 34], fill=(150, 108, 56, 255))
    for (dx, dy, r) in [(-4, 4, 5), (4, 0, 4)]:
        d.ellipse([C + dx - r, dy, C + dx + r, dy + 2 * r], fill=(230, 230, 220, 110))
    # глаза-стёкла
    G.eye(d, C - 8, 54, 4, (140, 255, 120))
    G.eye(d, C + 8, 54, 4, (140, 255, 120))
    # кран-носик
    d.line([C + 22, 60, C + 32, 66], fill=(220, 180, 110, 255), width=4)
    d.ellipse([C + 30, 66, C + 35, 72], fill=(140, 255, 120, 200))
    # ножки
    for dx in (-10, 10):
        d.line([C + dx, 76, C + dx, 82], fill=(110, 78, 40, 255), width=3)


def plevun(d, img):
    G.glow(d, C, 52, 32, (126, 200, 80), 50)
    # жаба
    d.ellipse([C - 30, 38, C + 30, 82], fill=(96, 150, 88, 255), outline=(52, 92, 50, 255))
    # гейзер на спине
    d.polygon([(C - 8, 40), (C + 8, 40), (C + 3, 14), (C - 3, 14)], fill=(70, 120, 62, 255))
    d.line([C, 14, C - 4, 4], fill=(160, 255, 140, 230), width=3)
    d.line([C, 14, C + 5, 2], fill=(160, 255, 140, 230), width=3)
    d.ellipse([C - 5, 0, C + 7, 8], fill=(190, 255, 170, 200))
    # глаза-линзы
    G.eye(d, C - 12, 42, 6, (255, 190, 90))
    G.eye(d, C + 12, 42, 6, (255, 190, 90))
    # лапы
    for dx in (-22, 22):
        d.ellipse([C + dx - 8, 70, C + dx + 8, 82], fill=(80, 130, 74, 255))


def poluden(d, img):
    G.glow(d, C, 46, 36, (255, 200, 90), 65)
    # бронзовая маска
    d.ellipse([C - 16, 30, C + 16, 62], fill=(200, 150, 60, 255), outline=(120, 84, 30, 255))
    d.line([C, 32, C, 60], fill=(120, 84, 30, 255), width=2)
    # лучистый венец
    for i in range(9):
        a = i * math.tau / 9
        x0 = C + math.cos(a) * 18
        y0 = 46 + math.sin(a) * 17
        x1 = C + math.cos(a) * 30
        y1 = 46 + math.sin(a) * 28
        d.line([x0, y0, x1, y1], fill=(255, 210, 110, 255), width=3)
    # глаза-щели
    d.line([C - 10, 42, C - 4, 44], fill=(60, 36, 12, 255), width=3)
    d.line([C + 4, 44, C + 10, 42], fill=(60, 36, 12, 255), width=3)
    # копьё-луч
    d.line([C + 20, 70, C + 34, 24], fill=(255, 230, 150, 255), width=4)
    d.polygon([(C + 34, 24), (C + 28, 30), (C + 36, 32)], fill=(255, 240, 170, 255))


def kostrovik(d, img):
    G.glow(d, C, 52, 32, (255, 140, 60), 60)
    # конус пламени
    for k, (w, a) in enumerate([(22, 90), (15, 160), (8, 230)]):
        d.polygon([(C - w, 56), (C + w, 56), (C + w // 4, 16 - k * 4), (C - w // 4, 16 - k * 4)],
                  fill=(255, 120 - k * 20, 40, a))
    # угольные глаза в пламени
    d.ellipse([C - 8, 40, C - 3, 46], fill=(40, 20, 10, 255))
    d.ellipse([C + 3, 40, C + 8, 46], fill=(40, 20, 10, 255))
    # бронзовые козлиные ноги
    for dx in (-14, 14):
        d.line([C + dx, 58, C + dx + 6, 76], fill=(150, 108, 52, 255), width=5)
        d.polygon([(C + dx + 2, 76), (C + dx + 12, 76), (C + dx + 10, 84)], fill=(120, 84, 40, 255))
    # камни у подножия
    for dx in (-24, 0, 24):
        d.ellipse([C + dx - 6, 78, C + dx + 6, 88], fill=(90, 88, 80, 255))
    # искры
    for (sx, sy) in [(-16, 22), (18, 30), (-8, 10)]:
        d.line([C + sx, sy, C + sx + 2, sy - 4], fill=(255, 200, 100, 230), width=2)


def zvonar(d, img):
    G.glow(d, C, 46, 32, (150, 255, 130), 55)
    # колокол-тело
    d.polygon([(C - 8, 20), (C + 8, 20), (C + 22, 62), (C - 22, 62)],
              fill=(170, 140, 70, 255), outline=(110, 88, 44, 255))
    d.arc([C - 22, 48, C + 22, 76], 0, 180, fill=(170, 140, 70, 255), width=8)
    # орнамент-полосы
    d.line([C - 16, 34, C + 16, 34], fill=(110, 88, 44, 255), width=2)
    d.line([C - 19, 48, C + 19, 48], fill=(110, 88, 44, 255), width=2)
    # глаз-язык внутри
    G.glow(d, C, 62, 8, (150, 255, 130), 70)
    d.ellipse([C - 5, 57, C + 5, 67], fill=(150, 255, 130, 255))
    # молоточки-руки
    for sx in (-1, 1):
        d.line([C + sx * 22, 44, C + sx * 32, 40], fill=(120, 100, 56, 255), width=4)
        d.ellipse([C + sx * 32 - 4, 36, C + sx * 32 + 4, 44], fill=(150, 120, 64, 255))
    # звуковые дуги
    for r, a in ((30, 130), (38, 90)):
        d.arc([C - r, 46 - r, C + r, 46 + r], 300, 60, fill=(150, 255, 130, a), width=2)
    # каменные лапы
    for dx in (-10, 10):
        d.rectangle([C + dx - 5, 74, C + dx + 5, 82], fill=(110, 108, 100, 255))


M8 = {
    'vagonchik': vagonchik, 'zatvor': zatvor, 'plakun': plakun,
    'nastoinik': nastoinik, 'plevun': plevun, 'poluden': poluden,
    'kostrovik': kostrovik, 'zvonar': zvonar,
}

if __name__ == '__main__':
    for name, fn in M8.items():
        G.plate(fn, (140, 130, 110)).save(os.path.join(OUT, name + '.png'))
        print('ICON OK', name)
    print('ICONS DONE')
