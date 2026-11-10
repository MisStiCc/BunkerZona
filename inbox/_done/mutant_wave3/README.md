# Вторая восьмёрка мутантов (волна 3) — ГОТОВА

## Что это

8 новых базовых мутантов под пачки (по 2 на роль), модели — Meshy
(image-to-3D по промптам Шедеврума v3, генерил владелец), конвейер
волны 2: нормализация → децимация (22–46k трис) → риг по классу силуэта
+ авто-веса → 4 клипа → текстуры ужаты до 1024 (2–4 МБ/GLB).
Godot 4.6.1: 8/8 грузятся, AnimationPlayer видит idle/walk/attack/death
(имена под base_mutant._match_clip).

## Состав пака

| Папка | Что |
|---|---|
| `models_anim/<id>_anim.glb` | 8 моделей (2.1–4.1 МБ) + `preview/` кадры |
| `cards/<id>.png` + `cards/gray/` | карточки 620px, рамка редкости |
| `avatars/avatar_<id>.png` | аватарки 256px |
| `hud_icons/<id>.png` | HUD-иконки 96px (стиль ability_icons з.23) |
| `models_raw/` | исходники Meshy (fbx + PBR), лицензия CC BY 4.0 |

Контрольные листы: `_review_wave3_models/_cards/_avatars/_icons.png`.

## Таблица (роли/редкости закрывают дыры пулов)

| id | Имя | Роль | Редкость | Класс рига | GLB |
|---|---|---|---|---|---|
| vagonchik | Вагончик | TANK | epic | quad (4 лапы) | 3.6 МБ |
| zatvor | Затвор | TANK | rare | strider (голем+щит) | 2.9 МБ |
| plakun | Плакун | HEAL | rare | stalk (ива) | 4.1 МБ |
| nastoinik | Настойник | HEAL | epic | blob (самовар) | 2.3 МБ |
| plevun | Плевун | DMG | epic | quad (жаба) | 2.4 МБ |
| poluden | Полуденник | DMG | legendary | floater (маска) | 2.1 МБ |
| kostrovik | Костровик | BUFF | rare | quad (баран) | 2.4 МБ |
| zvonar | Звонарь | BUFF | uncommon | hover (колокол) | 2.3 МБ |

Расклад редкостей 1/3/3/1 (у волны 2 было 3/2/1/2) — гача получает
эпиков; ролей по 2, пачки ТАНК/ЛЕЧ/УРОН/БАФ собираются из обеих волн.

## Блок данных для main (paste-ready, как волна 2)

```gdscript
const NEW_ORIGINALS_W3 := [
	{"id": "vagonchik", "name_ru": "Вагончик", "role": "TANK", "rarity": "epic",
		"gate": 38, "hp": 2.2, "dmg": 0.5, "speed": 0.8, "family": "construct"},
	{"id": "zatvor", "name_ru": "Затвор", "role": "TANK", "rarity": "rare",
		"gate": 24, "hp": 1.9, "dmg": 0.7, "speed": 0.9, "family": "construct"},
	{"id": "plakun", "name_ru": "Плакун", "role": "HEAL", "rarity": "rare",
		"gate": 20, "hp": 1.0, "dmg": 0.5, "speed": 0.9, "family": "flora"},
	{"id": "nastoinik", "name_ru": "Настойник", "role": "HEAL", "rarity": "epic",
		"gate": 36, "hp": 1.1, "dmg": 0.55, "speed": 0.9, "family": "construct"},
	{"id": "plevun", "name_ru": "Плевун", "role": "DMG", "rarity": "epic",
		"gate": 32, "hp": 0.95, "dmg": 1.4, "speed": 1.0, "family": "acid"},
	{"id": "poluden", "name_ru": "Полуденник", "role": "DMG", "rarity": "legendary",
		"gate": 48, "hp": 0.85, "dmg": 1.7, "speed": 1.2, "family": "light"},
	{"id": "kostrovik", "name_ru": "Костровик", "role": "BUFF", "rarity": "rare",
		"gate": 28, "hp": 0.95, "dmg": 0.6, "speed": 1.05, "family": "fire"},
	{"id": "zvonar", "name_ru": "Звонарь", "role": "BUFF", "rarity": "uncommon",
		"gate": 14, "hp": 1.05, "dmg": 0.5, "speed": 0.95, "family": "ritual"},
]
```

## Как встроить (по образцу волны 2)

1. `models/animals/<id>_anim.glb` ← `models_anim/` (вместе с
   текстурными .png/.jpg рядом — как у волны 2!).
2. `ui/cards/` + `ui/cards/gray/` ← `cards/` (mut_<id>.png при
   необходимости переименовать по схеме card_icon_path).
3. Иконки HUD: слить `hud_icons/` с `assets/ui/abilities/mutant/`.
4. Аватарки: `assets/ui/avatars/avatar_<id>.png`.
5. Блок данных — в MutantRoles/gacha (см. выше).

## Промпты

`shedevrum_prompts_v3.txt` (Звонарь — v3.1, «монах»/«язык» резал
фильтр Шедеврума). Зипы владельца сохранены в корне пака.

## Проверка

Godot 4.6.1: 8/8 по 4 клипа (после сжатия текстур — перепроверено).
Контрольные листы — визуально чистые. Плакун пережат дважды (95k→33k
трис). Риг авто-весами — при бою глянуть походку Плакуна (ива качается
сильно, амплитуда лоз 9°).

## CREDITS

Модели Meshy — CC BY 4.0 (атрибуция уже покрыта disclaim.credits по
волне 2, тот же генератор/тариф); риг/клипы/карточки/иконки — CC0.
