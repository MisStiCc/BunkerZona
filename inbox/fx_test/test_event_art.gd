# inbox/fx_test/test_event_art.gd
# Пак event_games_art (10.11): шапка-баннер в мини-играх, фон/рамка поля
# Хранилища, 9-патч попапа результатов. Живой прогон двух игр.
extends Node

func _ready() -> void:
	await get_tree().create_timer(1.2).timeout
	var gm = get_tree().get_first_node_in_group("game_manager")
	gm.current_save_data = load("res://data/save_data.gd").new()
        gm.save_locked = true
	var ok_banner := 0
	var ok_field := false
	var ok_popup := false
	# Хранилище: шапка + поле + попап результата (форс финиш)
	var vault: Node = GameVault.new()
	add_child(vault)
	await get_tree().create_timer(0.5).timeout
	for n in _all(vault):
		if n is TextureRect and n.texture != null:
			var p: String = n.texture.resource_path
			if "event_head_banner" in p:
				ok_banner += 1
			if "event_field_bg" in p:
				ok_field = true
	# попап результата Хранилища строится в _finish - зовём напрямую
	vault._finish()
	await get_tree().create_timer(0.3).timeout
	for n in _all(vault):
		if n is Panel:
			var sb: StyleBox = n.get_theme_stylebox("panel")
			if sb is StyleBoxTexture and "popup_frame" in str(sb.texture.resource_path):
				ok_popup = true
	print("VAULT banner=%d field=%s popup=%s" % [ok_banner, ok_field, ok_popup])
	# Болты: шапка
	var bolts: Node = load("res://ui/events/game_bolts.gd").new()
	add_child(bolts)
	await get_tree().create_timer(0.5).timeout
	var bolts_banner := false
	for n in _all(bolts):
		if n is TextureRect and n.texture != null and "event_head_banner" in n.texture.resource_path:
			bolts_banner = true
	print("BOLTS banner=", bolts_banner)
	vault.queue_free()
	bolts.queue_free()
	if ok_banner >= 1 and ok_field and ok_popup and bolts_banner:
		print("EVENT_ART_TEST_OK")
	else:
		print("EVENT_ART_TEST_FAIL")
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
