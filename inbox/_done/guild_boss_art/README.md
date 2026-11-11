# ГИЛЬД-БОСС: оформление арены (вкладка БОСС)

## Что это

Вкладка БОСС гильдии — голый VBox: мини-портрет 96px, серый ProgressBar,
кнопки в пустоте, сетка-фон. Пак даёт сцену арены. Контрольный лист
`_review_guild_boss.png`.

## Файлы

| Файл | Что |
|---|---|
| boss_arena_bg.png | фон 860×600: фиолетовая арена, плиты пола с перспективой, руины по углам, пятно света в центре, туман, виньетка |
| banner_guild_left/right.png | знамёна-фланги 90×220 (медальон с глазом гильдии, рваный низ) |
| hp_frame.png | 9-патч 160×28 рамка полосы HP (золото на фиолет) |

## Как встроить (рекомендация, не делал сам)

1. Ассеты → `assets/ui/guild/`.

2. **Фон арены** в панель (по паттерну store_panel):
```gdscript
var bg := TextureRect.new()
bg.texture = load("res://assets/ui/guild/boss_arena_bg.png")
bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
bg.stretch_mode = TextureRect.STRETCH_SCALE
bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
panel.add_child(bg)
panel.move_child(bg, 0)
```

3. **Портрет крупнее** — хелпер уже принимает размер, одна цифра:
```gdscript
prow.add_child(HuntCalendar.portrait(boss_id, 220.0))   # было 96.0
```
Портреты боссов уже в ассетах (boss_portraits, з.36) — Костолом
мгновенно станет центром вкладки. Для призрачных боссов (Туманница)
можно добавить лёгкое свечение: `modulate = Color(1.15, 1.1, 1.25)`.

4. **Полоса HP в рамку**:
```gdscript
var sb_bg := StyleBoxTexture.new()
sb_bg.texture = load("res://assets/ui/guild/hp_frame.png")
sb_bg.texture_margin_left = 10.0
sb_bg.texture_margin_right = 10.0
sb_bg.texture_margin_top = 9.0
sb_bg.texture_margin_bottom = 9.0
bar.add_theme_stylebox_override("background", sb_bg)
var sb_fill := StyleBoxFlat.new()
sb_fill.bg_color = Color("e06040")
sb_fill.set_corner_radius_all(4)
bar.add_theme_stylebox_override("fill", sb_fill)
bar.custom_minimum_size = Vector2(0, 24)
```

5. **Знамёна** (опционально): два TextureRect 90×220 по краям панели
   (anchor_left 0 / anchor_right 1), `MOUSE_FILTER_IGNORE`, за контентом.

## Проверка

Арена тёмная — текст и кнопки читаются (проверено контрастом);
знамёна симметричны; рамка HP растягивается до 320px без искажения углов.

## CREDITS

CC0 (PIL) — см. CREDITS.md.
