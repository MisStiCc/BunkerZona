# inbox/fx_test/test_storage_art.gd
# Встраивание пака storage_art (09.11): фон-текстура и иконки сундуков
# присутствуют в дереве панели СКЛАДА.
extends Node

func _ready() -> void:
	await get_tree().create_timer(1.2).timeout
	var gm = get_tree().get_first_node_in_group("game_manager")
	gm.current_save_data = load("res://data/save_data.gd").new()
        gm.save_locked = true
	gm.current_save_data.lab_data.storage["excl_choice"] = 2
	var g: Node = load("res://scenes/lab/lab.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(2.0).timeout
	var sp: Node = g._storage_panel
	if sp == null:
		g._on_lab_storage_pressed()
		await get_tree().create_timer(0.4).timeout
		sp = g._storage_panel
	if sp == null:
		print("NO_PANEL"); get_tree().quit(); return
	sp.open()
	await get_tree().create_timer(0.4).timeout
	var bg_found := false
	var chest_found := false
	for n in _all(sp):
		if n is TextureRect and n.texture != null:
			var p: String = n.texture.resource_path
			if "storage_bg.png" in p:
				bg_found = true
			if "chest_closed.png" in p:
				chest_found = true
	print("BG=", bg_found, " CHEST=", chest_found)
	if bg_found and chest_found:
		print("STORAGE_ART_TEST_OK")
	else:
		print("STORAGE_ART_TEST_FAIL")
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
