# -*- coding: utf-8 -*-
# UI-звуки склада/гильд-магазина: chest_open, chest_close, guild_buy (жетоны).
# Синтез numpy -> OGG чанками по 1 c (канон пайпа; большие буферы либsndfile
# ронял). Сэмпл-рейт 44100, моно, тихий уровень (-6..-10 dBFS) под UI.
import numpy as np
import soundfile as sf

SR = 44100
OUT = r'E:\StalkerRevert\StalkerRevert\inbox\ui_sfx_storage'
rng = np.random.default_rng(55)


def env(t, a, d, sustain=0.0, dur=None):
    """Атака-спад; t в секундах."""
    e = np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-np.maximum(t - a, 0) / d)
    if dur is not None:
        e[t > dur] = 0.0
    return e


def tone(f, dur, wave='sine', detune=0.0):
    t = np.arange(int(SR * dur)) / SR
    if wave == 'sine':
        w = np.sin(2 * np.pi * f * t)
    elif wave == 'tri':
        w = 2 * np.abs(2 * ((f * t) % 1) - 1) - 1
    elif wave == 'saw':
        w = 2 * ((f * t) % 1) - 1
    else:
        w = np.sign(np.sin(2 * np.pi * f * t))
    if detune:
        w += np.sin(2 * np.pi * (f + detune) * t)
    return t, w


def noise(dur):
    return np.arange(int(SR * dur)) / SR, rng.normal(0, 1, int(SR * dur))


def lowpass(x, alpha):
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += alpha * (x[i] - acc)
        y[i] = acc
    return y


def write_ogg(path, x, gain=0.35):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) or 1.0
    x = x / peak * gain
    with sf.SoundFile(path, 'w', samplerate=SR, channels=1, format='OGG', subtype='VORBIS') as f:
        chunk = SR  # 1 секунда
        for i in range(0, len(x), chunk):
            f.write(x[i:i + chunk].astype(np.float32))
    print('OK', path)


# ---------- 1. ОТКРЫТИЕ СУНДУКА (~1.1 c): скрип + стук + шиммер ----------
dur = 1.15
t = np.arange(int(SR * dur)) / SR
x = np.zeros_like(t)
# скрип петель: тихая пила 180->260 Гц с вибрато в первые 0.5 c
m = t < 0.5
fr = 180 + 160 * (t / 0.5)
x[m] += 0.16 * np.sin(2 * np.pi * fr[m] * t[m]) * env(t[m], 0.06, 0.28)
# деревянный стук крышки: низкий тон + шум, пик на 0.52 c
m = (t >= 0.5) & (t < 1.0)
tc = t[m] - 0.5
knock = np.sin(2 * np.pi * 92 * tc) * env(tc, 0.002, 0.05)
knock += lowpass(rng.normal(0, 1, len(tc)), 0.18) * env(tc, 0.001, 0.03) * 0.8
x[m] += 0.85 * knock
# золотой шиммер: три высоких колокольчика 1244/1568/2093 Гц, каскадом
for i, f in enumerate((1244.5, 1568.0, 2093.0)):
    m2 = (t >= 0.62 + i * 0.11) & (t < dur)
    tb = t[m2] - (0.62 + i * 0.11)
    x[m2] += 0.10 * np.sin(2 * np.pi * f * tb) * env(tb, 0.004, 0.16)
write_ogg(rf'{OUT}\chest_open.ogg', x, gain=0.4)

# ---------- 2. ЗАКРЫТИЕ СУНДУКА (~0.6 c): стук + щёлк замка ----------
dur = 0.6
t = np.arange(int(SR * dur)) / SR
x = np.zeros_like(t)
m = t < 0.5
tc = t[m]
x[m] += 0.9 * np.sin(2 * np.pi * 78 * tc) * env(tc, 0.002, 0.06)
x[m] += 0.6 * lowpass(rng.normal(0, 1, len(tc)), 0.14) * env(tc, 0.001, 0.035)
m = (t >= 0.3) & (t < dur)
tl = t[m] - 0.3
click = np.sin(2 * np.pi * 2100 * tl) * env(tl, 0.001, 0.012)
x[m] += 0.3 * click
write_ogg(rf'{OUT}\chest_close.ogg', x, gain=0.4)

# ---------- 3. ПОКУПКА ЗА ЖЕТОНЫ (~0.8 c): металлический приём + звон монет ----------
dur = 0.85
t = np.arange(int(SR * dur)) / SR
x = np.zeros_like(t)
# приём жетона в лоток: два клика металл + резонанс
for i, t0 in enumerate((0.0, 0.11)):
    m = (t >= t0) & (t < t0 + 0.3)
    tm = t[m] - t0
    hit = (np.sin(2 * np.pi * 620 * tm) + 0.5 * np.sin(2 * np.pi * 1310 * tm)) \
        * env(tm, 0.001, 0.045)
    x[m] += (0.5 - i * 0.15) * hit
# каскад монет: 6 коротких «дзынь» случайной высоты 1900-3200 Гц
for i in range(6):
    t0 = 0.28 + i * 0.075 + float(rng.uniform(-0.015, 0.015))
    f = float(rng.uniform(1900, 3200))
    m = (t >= t0) & (t < min(dur, t0 + 0.25))
    tm = t[m] - t0
    x[m] += 0.12 * (np.sin(2 * np.pi * f * tm) + 0.4 * np.sin(2 * np.pi * f * 2.51 * tm)) \
        * env(tm, 0.002, 0.09)
write_ogg(rf'{OUT}\guild_buy.ogg', x, gain=0.38)

print('SFX DONE')
