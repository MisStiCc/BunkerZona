# inbox/fx_test/test_shop_sections.gd
# Витрина гильд-магаза: 13 карточек + 4 секционных заголовка + скроллбар.
# Фикс 09.11: владелец думал что товары кончаются на крутках (скролл не виден).
extends Node

func _ready() -> void:
	await get_tree().create_timer(1.2).timeout
	var gm = get_tree().get_first_node_in_group("game_manager")
	gm.current_save_data = load("res://data/save_data.gd").new()
        gm.save_locked = true
	var g: Node = load("res://scenes/lab/lab.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(2.0).timeout
	g._on_guild_pressed()
	await get_tree().create_timer(0.4).timeout
	var overlay: Node = g._guild_overlay
	if overlay == null:
		print("NO_OVERLAY"); get_tree().quit(); return
	overlay._page = 3
	overlay._refresh()
	await get_tree().create_timer(0.4).timeout
	# список карточек - VBox внутри ScrollContainer тела страницы
	var body: Node = overlay._body
	var cards := 0
	var heads := 0
	var head_texts: Array = []
	var stack: Array = [body]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label:
			var t: String = n.text
			if t in ["КРУТКИ", "БИОМАССА", "ИСКРЫ ПРОБУЖДЕНИЯ", "РЕДКОЕ", "ROLLS", "BIOMASS", "AWAKENING SPARKS", "RARE"]:
				heads += 1
				head_texts.append(t)
		if n is PanelContainer:
			cards += 1
		for c in n.get_children():
			stack.append(c)
	var vsb_visible: bool = false
	for n in _all(body):
		if n is ScrollContainer:
			var bar: Node = n.get_v_scroll_bar()
			if bar != null:
				vsb_visible = vsb_visible or bar.custom_minimum_size.x >= 8.0
	print("CARDS=", cards, " SECTIONS=", heads, " ", head_texts, " VSB=", vsb_visible)
	if cards >= 13 and heads == 4 and vsb_visible:
		print("SHOP_SECTIONS_TEST_OK")
	else:
		print("SHOP_SECTIONS_TEST_FAIL")
	get_tree().quit()

func _all(root: Node) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out
