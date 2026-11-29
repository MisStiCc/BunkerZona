# БОССЫ ОХОТЫ v2 — 6 моделей из «new» (замена процедурных з.41)

## Что это

Владелец собрал пул Meshy-моделей в `new/` (50+ зипов). Из них выбраны
6 под роли боссов ОХОТЫ, собраны по конвейеру волны 3 с боссовыми
надбавками: **60–80k трис** (не дециматка волны 2), текстуры 2048,
высоты под текущие данные. Риг по классу силуэта + авто-веса, 4 клипа
(idle/walk/attack/death). Godot 4.6.1: 6/6, AnimationPlayer видит клипы.

## Выбор из `new/` (проверены превью, `_review_candidates.png`)

| id (в игре) | Модель из new | Высота | Трис | GLB | Класс рига |
|---|---|---|---|---|---|
| pozhiratel | Cragjaw Devourer | 4.5 м | 70k | 14.4 МБ | quad-тяжёлый |
| kostolom | The Saint of Bones | 6.0 м | 80k | 11.0 МБ | strider (humanoid) |
| tumannitsa | Liche lévitant, robe en lambeaux | 4.9 м | 60k | 10.0 МБ | hover (парение) |
| stolp | Inferno Abyssal Titan | 6.5 м | 80k | 6.7 МБ | hover |
| hromets | Blue Flame Wolf | 2.8 м | 60k | 7.1 МБ | quad-быстрый |
| mat_bolota | Guardian of the Ancient Forest | 4.0 м | 70k | 12.5 МБ | blob + лозы |

⚠ IP-брак из `new/`: Meshy_AI_Mephisto (Blizzard), Meshy_AI_Shinnok
(Mortal Kombat) — не трогать, релизные площадки не пропустят
(прецедент ff10_chimera). Остальные 10 кандидатов — в `models_raw/`
как запас (в т.ч. Abyssal_Shardmaw — резерв Пожирателя, Bone_Asphalt_Guardian
— резерв Костолома, hooded_reaper_rigged — УЖЕ с Mixamo-анимациями).

## Файлы

- `models_anim/<id>_anim.glb` (6 шт) — игровые модели
- `portraits/<id>.png` — 612px для календаря ОХОТЫ/арены гильд-босса
  (слот 220px уже встроен)
- `avatars/boss_<id>.png` — 256px
- `preview_v2/` — контрольные рендеры; `_review_candidates.png` — все 16
- `models_raw/` — исходники Meshy (CC BY 4.0), включая 10 запасных

## Как встроить (рекомендация, не делал сам)

1. `models/animals/<id>_anim.glb` ← `models_anim/` — имена совпадают с
   текущими процедурными, boss_base.gd подхватит автоматически (клипы
   idle/walk/attack/death). Старые процедурные GLB удалить/архив.
2. `ui/cards/bosses/<id>.png` ← `portraits/` — арена (220px) и календарь
   подхватят.
3. `assets/ui/avatars/boss_<id>.png` ← `avatars/` (если боссовые
   аватарки используются).
4. Скорость walk подгоняется speed_scale (схема химеры).

## Особенности ригов

- tumannitsa/stolp — hover-риги (speed 0): walk — лёгкое скольжение,
  idle — парение; Хромец — быстрый quad (F короткий).
- Пасть Пожирателя не выделена в отдельную кость — attack качает root
  (рывок). Если понадобится отдельный «клюв» для skill-анимаций — заявка.

## Проверка

Godot 4.6.1: 6/6 по 4 клипа (после сжатия — перепроверено). Листы:
`_review_bosses_v2.png` (модели), `_review_boss_portraits.png`
(портреты), `_review_candidates.png` (все 16 кандидатов из new).

## Лицензия

Модели Meshy — CC BY 4.0 (атрибуция «Meshy AI» уже в disclaim.credits
по волнам 2/3, новых источников не добавилось). Риг/клипы/портреты — CC0.
