# Рамка попапа СУНДУКА ВЫБОРА + иконки (ЗАДАЧА 46)

## Что это

Оформление складского попапа выбора эксклюзива (v0.33: «новый мутант —
открыть, повтор — копия на ферму»).

## Файлы

| Файл | Что |
|---|---|
| choice_frame.png | 9-патч 480×320: золото на дереве (родня склада/пропуска), блики, заклёпки |
| icon_new_mutant.png | 96px: силуэт мутанта со свечением + щиток-плюс |
| icon_repeat_feed.png | 96px: мешок корма со звездой + стрелка-петля (повтор) |

## Как встроить (рекомендация, не делал сам)

```gdscript
# рамка попапа (панель выбора):
var sb := StyleBoxTexture.new()
sb.texture = load("res://assets/ui/lab/choice_frame.png")
sb.texture_margin_left = 22.0
sb.texture_margin_right = 22.0
sb.texture_margin_top = 22.0
sb.texture_margin_bottom = 22.0
sb.set_content_margin_all(26)
panel.add_theme_stylebox_override("panel", sb)

# иконки двух опций (48-64px слева от текста кнопок/карточек):
"res://assets/ui/lab/icon_new_mutant.png"     # вариант «НОВЫЙ»
"res://assets/ui/lab/icon_repeat_feed.png"    # вариант «ПОВТОР -> КОРМ»
```
Путь кладки: `assets/ui/lab/` (рядом со storage_bg). Контрольный лист:
`inbox/triada_44_46/_review_triada.png` (рамка + обе иконки).

CC0 — CREDITS.md.
