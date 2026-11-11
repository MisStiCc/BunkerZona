# БОЕВОЙ ПРОПУСК: графика трека наград (D16/D25)

## Что это

Трек пропуска (`_make_chest_tile` / `_make_prem_tile` в
lab_controller.gd) до сих пор текстовый — главный уже оставил СЛОТ
ГРАФИКИ в премиум-плитке (CenterContainer `art`, «замена на TextureRect
по факту поставки assets/ui/pass/»). Пак закрывает поставку полностью:
5 сундуков бесплатного ряда, 9 иконок премиум-наград, баннер шапки.
Контрольный лист `_review_pass.png`.

## Файлы

### `chests/` — бесплатный ряд (по `Prog.chest_kind(tier)`)
| Файл | Сундук | эмблема |
|---|---|---|
| chest_wood.png | ДЕРЕВЯННЫЙ | — |
| chest_military.png | ВОЕННЫЙ | красная звезда |
| chest_science.png | НАУЧНЫЙ | атом |
| chest_gold.png | ЗОЛОТОЙ (каждая 5-я) | корона |
| chest_black.png | ЧЁРНЫЙ ЯЩИК (милстоуны 10/20/30) | череп, фиолет |

### `rewards/` — премиум-слот (96px, золотые плиты)
| Файл | Награда (ключ payload) |
|---|---|
| reward_rolls_mut.png | rolls_mut |
| reward_rolls_art.png | rolls_art |
| reward_bio.png | bio |
| reward_frame.png | cos_frame |
| reward_avatar.png | cos_avatar |
| reward_title.png | cos_title |
| reward_set.png | cos_set (милстоуны 10/20/30) |
| reward_excl.png | excl_mut / excl_art / ex_mut_name / ex_an_name |
| reward_choice.png | excl_choice (сундук выбора на склад) |

### `pass_banner.png` — шапка 940×120 над треком (текст добавит Label).

## Как встроить (рекомендация, не делал сам)

1. Ассеты → `assets/ui/pass/`.

2. **Сундук-плитка**: вместо текстового имени — иконка сверху:
```gdscript
var ic := TextureRect.new()
ic.texture = load("res://assets/ui/pass/chests/chest_%s.png" % kind)
ic.custom_minimum_size = Vector2(0, 72)
ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
ic.modulate = Color(1, 1, 1, 0.45) if claimed else Color.WHITE
v.add_child(ic)   # после num, перед name_l
```

3. **Премиум-слот** (готовый `art`): заменить glyph ✦ на иконку по типу:
```gdscript
func _prem_icon_path(prem: Dictionary) -> String:
    if prem.has("cos_set"): return "res://assets/ui/pass/rewards/reward_set.png"
    if prem.has("cos_frame"): return "res://assets/ui/pass/rewards/reward_frame.png"
    if prem.has("cos_avatar"): return "res://assets/ui/pass/rewards/reward_avatar.png"
    if prem.has("cos_title"): return "res://assets/ui/pass/rewards/reward_title.png"
    if prem.has("excl_choice"): return "res://assets/ui/pass/rewards/reward_choice.png"
    if prem.has("ex_mut_name") or prem.has("excl_mut") \
            or prem.has("ex_an_name") or prem.has("excl_art"):
        return "res://assets/ui/pass/rewards/reward_excl.png"
    if prem.has("rolls_mut") and int(prem["rolls_mut"]) >= int(prem.get("rolls_art", 0)):
        return "res://assets/ui/pass/rewards/reward_rolls_mut.png"
    if prem.has("rolls_art"):
        return "res://assets/ui/pass/rewards/reward_rolls_art.png"
    if prem.has("bio"):
        return "res://assets/ui/pass/rewards/reward_bio.png"
    return ""
# в _make_prem_tile, внутри if milestone (и для не-милстоунов тоже):
var ip := _prem_icon_path(prem)
if ip != "":
    var tex := TextureRect.new()
    tex.texture = load(ip)
    tex.custom_minimum_size = Vector2(0, 52)
    tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    tex.modulate = Color(1, 1, 1, 1.0 if _tp_pass and not prem_claimed else 0.5)
    art.add_child(tex)
else:
    # старый glyph ✦ как фолбэк
```
Сложные ступени (10/20/30: аватар+крутки+био+эксклюзивы) — иконка
ключевой награды (аватар/титул/КОМПЛЕКТ), состав остаётся текстом снизу.

4. **Баннер**: TextureRect 940×120 над `pts_row` в построении панели задач.

## Проверка

Все 15 иконок на тёмном листе читаются; сундуки различаются силуэтом
эмблем (звезда/атом/корона/череп) даже в ч/б. Премиум-иконки выдержат
52px слота (проверено уменьшением до 48px).

## CREDITS

CC0 (PIL) — см. CREDITS.md.
