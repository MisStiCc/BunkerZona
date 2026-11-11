# Иконки ПРИЗОВ ЕЖЕДНЕВНОГО КАЛЕНДАРЯ (ЗАДАЧА 45)

## Что это

4 иконки 64px в стиле серий currency (золотые монеты с глифом) — под
плитки календаря входа лабы вместо текста. Контрольный лист
`_review_prizes.png`.

## Файлы

| Файл | Приз | Глиф |
|---|---|---|
| prize_biomass.png | биомасса | клякса-капля с пузырями |
| prize_rolls_mut.png | крутки мутантов | зелёная звезда |
| prize_rolls_art.png | крутки аномалий | синий кристалл |
| prize_super_roll.png | супер-крутка | двойная звезда (золото+оранж) |

## Как встроить (рекомендация, не делал сам)

В плитках календаря (`_build_calendar_popup`, ряд дней) вместо текстовой
строки приза:

```gdscript
var ip := "res://assets/ui/currency/prize_%s.png" % prize_kind
if ResourceLoader.exists(ip):
        var ic := TextureRect.new()
        ic.texture = load(ip)
        ic.custom_minimum_size = Vector2(40, 40)
        ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        tile.add_child(ic)
```
Имена = `prize_` + ключ приза. Путь кладки: `assets/ui/currency/`
(рядом с icon_*) — стиль родной, «свои» монеты.

CC0 — CREDITS.md.
