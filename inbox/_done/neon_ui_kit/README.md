# НЕОН-КИТ панелей (референс владельца: «как на сайте, живое, игрушка»)

## Что это

Референс — hero сайта NEON.DEV: неон, градиенты, бегущие строки, пульс.
Для Зоны это переведено в «электра»-версию: тёмные панели с неоновыми
кромками/сеткой (циан = электро-аномалии, золото = пропуск, фиолет =
гильдия) + РЕЦЕПТЫ анимаций кодом, которые делают UI живым. Без
розово-киберпанковской пошлости — палитры согласованы с уже встроенным.

## Файлы

| Файл | Что |
|---|---|
| panel_cyan/purple/gold.png | фоны панелей 900×600: градиент, неон-сетка, кромка-свечение, «созвездия» |
| frame_cyan/gold/purple.png | 9-патч рамки 140×88 со светящейся кромкой |
| spark_cyan/gold/purple.png | спрайты частиц 32px для GPUParticles2D |
| badge_cyan/gold.png | бейдж 240×44 с тремя индикаторами (пульс кодом) |
| marquee_cyan/gold.png | подложка бегущей строки 820×36 |

## Рецепты анимаций (Godot 4, копипаста для main)

### 1. Пульс кромки/бейджа (жизнь)
```gdscript
var tw := create_tween().set_loops()
tw.tween_property(badge, "modulate", Color(1.4, 1.4, 1.4), 0.9) \
        .set_trans(Tween.TRANS_SINE)
tw.tween_property(badge, "modulate", Color.WHITE, 0.9).set_trans(Tween.TRANS_SINE)
```

### 2. Бегущая строка (marquee)
```gdscript
# Label поверх marquee_<pal>.png, текст x2 (для бесшовности),
# клипирующий Control-родитель
var tw := create_tween().set_loops()
tw.tween_property(label, "position:x", -label.size.x / 2.0, 14.0)
tw.tween_property(label, "position:x", 0.0, 0.0)
```

### 3. Частицы-искры над панелью
```gdscript
var p := GPUParticles2D.new()
p.amount = 14
p.lifetime = 3.0
p.preprocess = 2.0
var pm := ParticleProcessMaterial.new()
pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RECTANGLE
pm.emission_rect_extents = Vector2(panel.size.x / 2, 10)
pm.gravity = Vector2(0, -18)          # искры всплывают
pm.initial_velocity_min = 6.0
pm.initial_velocity_max = 16.0
pm.scale_min = 0.4
pm.scale_max = 1.0
p.process_material = pm
var td := ParticleDrawMaterial... # см. ниже: draw pass с текстурой
var quad := QuadMesh.new(); quad.size = Vector2(10, 10)
p.draw_pass_1 = quad
# материал с текстурой spark_<pal>.png:
var bm := StandardMaterial3D.new()
bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
bm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
bm.albedo_texture = load("res://assets/ui/neon/spark_cyan.png")
bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
p.draw_pass_1.material = bm   # через SurfaceMaterial у QuadMesh
p.position = Vector2(panel.size.x / 2, panel.size.y - 8)
panel.add_child(p)
```

### 4. Hover-подсветка кнопок (умный отклик)
```gdscript
btn.mouse_entered.connect(func():
        var tw := create_tween()
        tw.tween_property(btn, "modulate", Color(1.25, 1.25, 1.2), 0.12))
btn.mouse_exited.connect(func():
        create_tween().tween_property(btn, "modulate", Color.WHITE, 0.18))
```

### 5. Появление панели (smart-вход)
```gdscript
panel.modulate.a = 0.0
panel.position.y += 24
var tw := create_tween().set_parallel()
tw.tween_property(panel, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC)
tw.tween_property(panel, "position:y", panel.position.y - 24, 0.26) \
        .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
```

### 6. Кромка-рамка вместо StyleBoxFlat
```gdscript
var sb := StyleBoxTexture.new()
sb.texture = load("res://assets/ui/neon/frame_cyan.png")
sb.texture_margin_left = 18.0
sb.texture_margin_right = 18.0
sb.texture_margin_top = 18.0
sb.texture_margin_bottom = 18.0
sb.set_content_margin_all(12)
```

## Куда применять первым (рекомендация)
1. Гильдия (вкладка БОСС — поверх boss_arena_bg): purple-панель + частицы.
2. Трек пропуска: gold-панель + бейдж «★ ЗАБРАТЬ ВСЁ» с пульсом.
3. Гача: cyan-рамки на карточках крутки + marquee «шансы» полосой.

## CREDITS

CC0 (PIL) — см. CREDITS.md.
