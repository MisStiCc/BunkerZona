# Оформление ивентовых мини-игр + попапы забега (аудит 10.11)

## Что это

4 мини-игры рисуют поле кодом без единого ассета (game_bolts, game_chain,
game_labyrinth, game_vault — везде: чёрный ColorRect на весь экран +
центральная панель 640×640 с плоским StyleBoxFlat). Пак даёт единое
оформление: фон поля, рамка-оверлей, шапка, рамка попапов, стрелки.
Контрольный лист `_review_event_games.png`.

## Файлы

| Файл | Что | Для чего |
|---|---|---|
| event_field_bg.png | 640×640: тёмное поле, сетка-миллиметровка, аномальные пятна по КРАЯМ (центр чистый — фигурам игры ничего не мешает) | фон центральной панели |
| event_field_frame.png | 640×640 оверлей: hazard-рамка + золотые скобы-уголки, центр прозрачен | поверх поля (растянуть на ту же панель) |
| event_head_banner.png | 940×110: шестерня, орбиты, рваные кромки, тёмная полоса под Label | шапка экрана игры (заголовок из кода поверх) |
| popup_frame.png | 96×48 9-патч золото | run_popups (всплывашки наград забега) |
| arrow_left.png / arrow_right.png | 20px золотые | save_slot_selector (◀▶ текстом) |

## Как встроить (рекомендация, не делал сам)

В каждый из 4 `_build()` — один и тот же паттерн (панель `panel`,
контейнер `v` уже существуют):

```gdscript
var bg := TextureRect.new()
bg.texture = load("res://assets/ui/events/event_field_bg.png")
bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
bg.stretch_mode = TextureRect.STRETCH_SCALE
bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
panel.add_child(bg)
panel.move_child(bg, 0)
var fr := TextureRect.new()
fr.texture = load("res://assets/ui/events/event_field_frame.png")
fr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
panel.add_child(fr)   # поверх фона, под контентом
panel.move_child(fr, 1)
```

Шапка — TextureRect (0, −?) над панелью или первым элементом корневого
Control; заголовок `head` оставить поверх (текст в арте отсутствует).
Попапы (run_popups.gd): `StyleBoxTexture` с popup_frame.png,
texture_margin 12/12/12/10, content_margin 10. Стрелки: `icon` на
prev/next-кнопки слот-селектора.

Путь кладки: `assets/ui/events/`.

## Эмодзи-хвосты HUD (⚡🧬🔒👥✦) — без новых ассетов

Все 5 глифов уже в `assets/ui/status/` (status_energy, status_lock,
status_stalkers, status_exclusive + currency). Перевод строк цен на
RichTextLabel: `"[img=20]res://assets/ui/status/status_energy.png[/img] %d"`.
Решение за тобой — текст сейчас читаем, это полировка.

## Проверка

Фон не конфликтует с фигурами игр (пятна только по краям, центр темнее);
рамка не ловит мышь (IGNORE); на 4-й игре (тест-стенд) выглядит так же.

## CREDITS

CC0, процедурный PIL — см. CREDITS.md.
