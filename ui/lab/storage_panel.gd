# ui/lab/storage_panel.gd
extends CanvasLayer
class_name LabStoragePanel

## СКЛАД (задача владельца): сундуки и расходники магазина ложатся сюда,
## открываются отсюда же. Сундук «Эксклюзив на выбор»: окно выбора -
## новый эксклюзив открывается, повтор идёт кормом на ферму.

const COL_GOLD := Color("ffd94d")
const COL_TEXT := Color(0.92, 0.9, 0.8)
const COL_DIM := Color(0.72, 0.7, 0.58)

var _root: Control = null
var _list: VBoxContainer = null
var _choice_box: VBoxContainer = null

func build() -> void:
	layer = 21
	if _root == null:
		_root = Control.new()
		add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			close())
	_root.add_child(dim)

	var panel := Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	var vp := get_viewport().get_visible_rect().size
	var w: float = clampf(vp.x * 0.6, 380.0, 640.0)
	panel.offset_left = -w * 0.5
	panel.offset_right = w * 0.5
	panel.offset_top = -vp.y * 0.38
	panel.offset_bottom = vp.y * 0.38
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.031, 0.045, 0.026, 0.99)
	sb.border_color = COL_GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	# Арт-фон СКЛАДА (пак inbox/storage_art, встроено 09.11): дощатый настил
	# с лампой - по паттерну store_panel (bg под контентом)
	if ResourceLoader.exists("res://assets/ui/lab/storage_bg.png"):
		var bg := TextureRect.new()
		bg.texture = load("res://assets/ui/lab/storage_bg.png")
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(bg)
		panel.move_child(bg, 0)
	_root.add_child(panel)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 16
	v.offset_right = -16
	v.offset_top = 12
	v.offset_bottom = -12
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	var title := Label.new()
	title.text = Loc.t("stor.title")
	title.add_theme_font_override("font", BunkerUI.font_title())
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", COL_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(SwipeHelper.attach(scroll, false))
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)

	_list = box
	_choice_box = null

	var close_btn := Button.new()
	close_btn.text = Loc.t("lab.back")
	close_btn.custom_minimum_size = Vector2(200, 48)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	BunkerUI.style_button(close_btn, "steel", 15)
	close_btn.pressed.connect(close)
	v.add_child(close_btn)


func open() -> void:
	if _root == null:
		build()
	_refresh()
	_root.visible = true
	# Smart-вход (неон-кит, 11.11)
	for ch in _root.get_children():
			if ch is Panel:
					BunkerUI.popup_enter(ch)
					break


func close() -> void:
	var sm_c = get_tree().get_first_node_in_group("sound_manager")
	if sm_c and sm_c.has_method("play_sound"):
		sm_c.play_sound("chest_close", 0.8)   # щёлк замка (пак ui_sfx_storage)
	if _root:
		_root.visible = false


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	var gm = get_tree().get_first_node_in_group("game_manager")
	if gm == null or gm.current_save_data == null:
		return
	var lab = gm.get_lab_data()
	var any := false
	for key in lab.storage:
		var n: int = int(lab.storage[key])
		if n <= 0:
			continue
		any = true
		_list.add_child(_make_item_row(str(key), n))
	if not any:
		var empty := Label.new()
		empty.text = Loc.t("stor.empty")
		empty.add_theme_color_override("font_color", COL_DIM)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(empty)


func _make_item_row(key: String, n: int) -> Control:
	var row := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.09, 0.06, 0.95)
	sb.border_color = Color(0.26, 0.29, 0.21, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(8)
	row.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	row.add_child(h)
	# Иконка сундука (пак storage_art): закрытый - предмет ждёт открытия
	if ResourceLoader.exists("res://assets/ui/lab/chest_closed.png"):
		var ci := TextureRect.new()
		ci.texture = load("res://assets/ui/lab/chest_closed.png")
		ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ci.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ci.custom_minimum_size = Vector2(48, 48)
		h.add_child(ci)
	var name_l := Label.new()
	name_l.text = "%s x%d" % [Loc.t("stor.item_" + key), n]
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.add_theme_color_override("font_color", COL_TEXT)
	h.add_child(name_l)
	var use := Button.new()
	use.text = Loc.t("stor.open")
	use.custom_minimum_size = Vector2(140, 44)
	BunkerUI.style_button(use, "primary", 14)
	use.pressed.connect(_on_open_item.bind(key))
	h.add_child(use)
	return row


func _on_open_item(key: String) -> void:
	_play_click()
	# Скрип петель + шиммер (пак ui_sfx_storage, 10.11)
	var sm_o = get_tree().get_first_node_in_group("sound_manager")
	if sm_o and sm_o.has_method("play_sound"):
		sm_o.play_sound("chest_open", 0.9)
	if key == "excl_choice":
		_show_exclusive_choice()
	else:
		_toast(Loc.t("stor.unknown"))


## Сундук эксклюзива: окно ВЫБОРА (новый - открыть, повтор - корм на ферму)
func _show_exclusive_choice() -> void:
	# Заменяем список на выбор
	for c in _list.get_children():
		c.queue_free()
	_choice_box = _list
	var gm = get_tree().get_first_node_in_group("game_manager")
	var lab = gm.get_lab_data() if gm else null
	if lab == null:
		return
	# Рамка сундука выбора (пак excl_choice_art, 11.11): 9-патч на список
	if ResourceLoader.exists("res://assets/ui/lab/choice_frame.png"):
			var cf := NinePatchRect.new()
			cf.texture = load("res://assets/ui/lab/choice_frame.png")
			cf.patch_margin_left = 22
			cf.patch_margin_right = 22
			cf.patch_margin_top = 22
			cf.patch_margin_bottom = 22
			cf.set_anchors_preset(Control.PRESET_FULL_RECT)
			cf.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_list.add_child(cf)
			_list.move_child(cf, 0)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	hrow.alignment = BoxContainer.ALIGNMENT_CENTER
	_list.add_child(hrow)
	# Открытый сундук (пак storage_art): выбор изнутри
	if ResourceLoader.exists("res://assets/ui/lab/chest_open.png"):
		var oi := TextureRect.new()
		oi.texture = load("res://assets/ui/lab/chest_open.png")
		oi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		oi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		oi.custom_minimum_size = Vector2(40, 40)
		hrow.add_child(oi)
	var header := Label.new()
	header.text = Loc.t("stor.excl_pick")
	header.add_theme_font_override("font", BunkerUI.font_title())
	header.add_theme_font_size_override("font_size", 17)
	header.add_theme_color_override("font_color", COL_GOLD)
	hrow.add_child(header)
	for ex in GachaData.EXCLUSIVE_MUTANTS:
		var t := str(ex["type"])
		var owned: bool = lab.unlocked_mutants.has(t)
		_list.add_child(_make_excl_row(t, true, owned))
	for ax in GachaData.EXCLUSIVE_ANOMALIES:
		var t2 := str(ax["type"])
		var owned2: bool = lab.exclusive_anomalies.has(t2)
		_list.add_child(_make_excl_row(t2, false, owned2))


func _make_excl_row(type: String, is_mutant: bool, owned: bool) -> Control:
	var row := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.09, 0.06, 0.95)
	sb.border_color = COL_GOLD if not owned else Color(0.26, 0.29, 0.21, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(6)
	row.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	row.add_child(h)
	var icon := TextureRect.new()
	icon.texture = load(GachaData.card_icon_path(type, is_mutant, false))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(44, 44)
	h.add_child(icon)
	var name_l := Label.new()
	name_l.text = Loc.type_name(type) + ("   ·  " + Loc.t("stor.excl_owned") if owned else "")
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.add_theme_color_override("font_color", COL_TEXT if not owned else COL_DIM)
	h.add_child(name_l)
	# Иконка статуса (пак excl_choice_art): новый - силуэт с плюсой,
	# повтор - мешок корма
	var st_icon := "res://assets/ui/lab/icon_new_mutant.png" if not owned else "res://assets/ui/lab/icon_repeat_feed.png"
	if ResourceLoader.exists(st_icon):
			var si := TextureRect.new()
			si.texture = load(st_icon)
			si.custom_minimum_size = Vector2(36, 36)
			si.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			si.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			si.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(si)
	var take := Button.new()
	take.text = Loc.t("stor.excl_take")
	take.custom_minimum_size = Vector2(150, 40)
	BunkerUI.style_button(take, "primary" if not owned else "steel", 13)
	take.pressed.connect(_on_take_exclusive.bind(type, is_mutant))
	h.add_child(take)
	return row


func _on_take_exclusive(type: String, is_mutant: bool) -> void:
	_play_click()
	var gm = get_tree().get_first_node_in_group("game_manager")
	if gm == null:
		return
	# Списываем сундук
	var lab = gm.get_lab_data()
	lab.storage["excl_choice"] = int(lab.storage.get("excl_choice", 0)) - 1
	if int(lab.storage.get("excl_choice", 0)) <= 0:
		lab.storage.erase("excl_choice")
	# Выдача: новый - разблокировка, повтор - копия на ферму (корм!) / +400 био
	var status := "new"
	if is_mutant:
		var res: Dictionary = gm.grant_exclusive_mutant(type)
		status = str(res.get("status", "new"))
	else:
		status = gm.grant_exclusive_anomaly(type)
	gm.save_to_active_slot()
	var sm = get_tree().get_first_node_in_group("sound_manager")
	if sm and sm.has_method("play_sound"):
		sm.play_sound("guild_coin", 0.8)
	var sm_t = get_tree().get_first_node_in_group("sound_manager")
	if sm_t and sm_t.has_method("play_sound"):
		sm_t.play_sound("guild_buy", 0.7)   # забор из сундука - монетка
	if is_mutant and status == "dup":
		_toast(Loc.t("stor.excl_dup_fodder", {"name": Loc.type_name(type)}))
	elif not is_mutant and status == "dup":
		_toast(Loc.t("stor.excl_dup_bio"))
	else:
		_toast(Loc.t("stor.excl_new", {"name": Loc.type_name(type)}))
	_refresh()


func _toast(text: String) -> void:
	var sm = get_tree().get_first_node_in_group("sound_manager")
	if sm and sm.has_method("play_sound"):
		sm.play_sound("ui_click", 0.5)
	# плашка поверх списка; повтор->корм помечаем мешком (пак storage_art)
	var is_dup: bool = "stor.excl_dup" in text or Loc.t("stor.excl_dup_fodder", {"name": ""}) in text or Loc.t("stor.excl_dup_bio") in text
	if is_dup and ResourceLoader.exists("res://assets/ui/lab/icon_feed.png"):
		var nrow := HBoxContainer.new()
		nrow.add_theme_constant_override("separation", 6)
		nrow.alignment = BoxContainer.ALIGNMENT_CENTER
		_list.add_child(nrow)
		var fi := TextureRect.new()
		fi.texture = load("res://assets/ui/lab/icon_feed.png")
		fi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fi.custom_minimum_size = Vector2(28, 28)
		nrow.add_child(fi)
		var nl := Label.new()
		nl.text = text
		nl.add_theme_color_override("font_color", Color("a8ff7a"))
		nrow.add_child(nl)
		return
	var note := Label.new()
	note.text = text
	note.add_theme_color_override("font_color", Color("a8ff7a"))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(note)


func _play_click() -> void:
	var sm = get_tree().get_first_node_in_group("sound_manager")
	if sm and sm.has_method("play_sound"):
		sm.play_sound("ui_click", 0.5)
