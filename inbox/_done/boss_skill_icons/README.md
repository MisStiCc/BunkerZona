# Иконки СКИЛЛОВ БОССОВ (ЗАДАЧА 44)

## Что это

9 иконок 48px по skill id из `data/boss_hunt_data.gd` SKILLS. Стиль
ability_icons з.23 (та же тёмная плашка со срезанными углами, окантовка
нейтральная). Контрольный лист `_review_triada.png` (ряд 1).

## Файлы (= skill id + префикс)

| Файл | Скилл | Глиф |
|---|---|---|
| skill_quake.png | quake | кольца ударной волны + трещины |
| skill_blink.png | blink | туман-дуги + пунктирный силуэт |
| skill_dot_zone.png | dot_zone | кислотная лужа с пузырями |
| skill_summon.png | summon | фигура + две малые (призыв) |
| skill_dash.png | dash | шеврон рывка со шлейфом |
| skill_shield.png | shield | щит с крестом |
| skill_regen.png | regen | крест + листик |
| skill_vampiric.png | vampiric | клыки + капля |
| skill_stun_nearest.png | stun_nearest | молния в кольце-цели |

## Как встроить (рекомендация, не делал сам)

Календарь охоты (строки боссов, рядом с чертами) и вкладка БОСС гильдии:

```gdscript
var p := "res://assets/ui/hunt/skills/%s.png" % str(sk["id"])
if ResourceLoader.exists(p):
        var ic := TextureRect.new()
        ic.texture = load(p)
        ic.custom_minimum_size = Vector2(24, 24)
        ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        row.add_child(ic)
```
Имена файлов = `skill_` + id — удобно `%s` на цикле. Путь кладки:
`assets/ui/hunt/skills/`. Лист всех девяти: `_review_triada.png`.

CC0 — CREDITS.md.
