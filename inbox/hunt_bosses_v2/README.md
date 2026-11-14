# БОССЫ ОХОТЫ v2 — промпты и план замены (Шедеврум → Meshy → конвейер)

## Что это

Шесть процедурных боссов ОХОТЫ (з.41, примитивы) заменяются на Meshy-
модели по картинкам владельца. Промпты: `shedevrum_prompts_bosses.txt`.

## Ход (как волне 3)

1. Шедеврум: 1:1, по 3-4 варианта (если площадка резнет — скажи номер,
   перепишу конкретный).
2. Meshy image-to-3D по отобранным.
3. Файлы выложить в `inbox/hunt_bosses_v2/models/<id>/`:
   ids: `pozhiratel`, `kostolom`, `tumannitsa`, `stolp`, `hromets`,
   `mat_bolota`.

## Что я соберу (конвейер волны 3 + боссовые надбавки)

- Риг по классу силуэта (задам по каждому: pozhiratel=quad-тяжёлый,
  kostolom=colossal, tumannitsa=ghost-hover, stolp=pillar-hover,
  hromets=tripod-strider, mat_bolota=blob-with-vines), 4 клипа.
- **Бюджет трис 60–80k** (боссы, крупные планы) — не дециматка волны 2.
- Целевые высоты: pozhiratel 4.5, kostolom 6.0, tumannitsa 4.9 (как
  сейчас), stolp 6.5, hromets 2.8, mat_bolota 4.0.
- Арт-пакет: портреты 612px (замена boss_portraits з.36), аватарки,
  крупный для арены гильд-босса (уже слот 220px), бестиарий.
- Godot-гейт: 4 клипа на каждом.

## Соответствие старым данным (не менять в коде)

| id | Роль | Класс | Особенность сборки |
|---|---|---|---|
| pozhiratel | глотка, speed 1.3 | quad | пасть — отдельная кость для attack |
| kostolom | костяной, speed 1.1 | colossal (humanoid) | тяжёлая походка, amp выше |
| tumannitsa | парение, speed 0 | ghost-hover | ходьбы нет — только hover idle |
| stolp | столп, speed 0 | pillar-hover | лёгкое вращение венца |
| hromets | хищник, speed 2.4 | tripod-strider | быстрая походка, F короткий |
| mat_bolota | матрона, speed 0.8 | blob + vines | выводок — не анимируется (декор) |

## Лицензия

Модели Meshy — CC BY 4.0 (атрибут «Meshy AI» уже в disclaim.credits).
Риг/клипы/карточки — CC0.
