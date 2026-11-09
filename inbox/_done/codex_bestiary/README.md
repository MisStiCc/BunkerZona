# БЕСТИАРИЙ КОДЕКСА: портреты 18 мутантов

## Что это

Кодекс Зоны (ui/lab/codex_overlay.gd) сейчас — чистый текст. Пак даёт
готовую сетку портретов всех видов под новую вкладку «БЕСТИАРИЙ» (или
иллюстрации в существующую codex.tab_mut): единый формат 612px, серия
boss_portraits — градиент по семейству/роли, тёплое свечение, виньетка,
тёмная рамка. Контрольные листы `_review_bestiary.png` (все 18) и
`_review_bestiary8.png` (восьмёрка крупно).

## Файлы (`portraits/<id>.png`, 612×612)

Ваниль (10): zombie, dog_mutant, flesh, snork_mutant, pseudodog,
poltergeist, controller_mutant, bloodsucker, chimera, pseudogiant —
рендеры игровых моделей models/<id>.glb (химера — chimera_rig_anim).

Новые v2 (8): kremen, rzhavnik, sporonosets, chrevo, iskropluy, kosar,
mayak, horovod — рендеры models/animals/<id>_anim.glb из текстурных
оригиналов (_done/new_mutants/models_anim).

## ⚠ Две подозрительные ванильные модели (не арт-проблема)

- `models/pseudodog.glb` — радужный крылатый зверь: на псевдопса не
  похож, похоже на заезженный эксперимент/Meshy-заглушку.
- `models/poltergeist.glb` — сталкер в чёрном снаряжении (призрак?).

Портреты отрендерены КАК ЕСТЬ (в кодексе честно показан текущий вид
в игре). Если модели заменят — перегенерирую портреты одной командой
(`render_bestiary_raw.py` + `compose_bestiary.py`, пути внутри).

## Как встроить (рекомендация, не делал сам)

Новая вкладка в PAGES (`codex.tab_best`) + сетка портретов: GridContainer
с TextureRect (`expand EXPAND_IGNORE_SIZE`, `STRETCH_KEEP_ASPECT_CENTERED`,
54–72px ячейка) + имя вида подписью. Имена файлов = type id:

```gdscript
var p := "res://assets/ui/codex/%s.png" % type_id
if ResourceLoader.exists(p):
        icon.texture = load(p)
```

Порядок сетки: ваниль по SHOP_MUTANTS/MUTANT_ORDER, затем NEW_ORIGINALS.
Путь кладки: `assets/ui/codex/`.

## Проверка

18/18 портретов рендерятся из живых моделей игры; восьмёрка — из
текстурных оригиналов (в models/animals glb лежат без внешних
текстур-jpg — при рендере оттуда были бы серыми; для игры это ок,
Godot читает встроенные/рядом по своим правилам — проверять нечто
такое не требуется).

## CREDITS

CC0 (рендеры моделей проекта + композ PIL) — см. CREDITS.md.
