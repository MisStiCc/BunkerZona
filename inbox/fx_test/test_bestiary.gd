# inbox/fx_test/test_bestiary.gd
# Бестиарий кодекса (пак codex_bestiary, 10.11): вкладка 9-я, сетка 18
# портретов с текстурами, имена из Loc.type_name. Звуки склада: ключи
# chest_open/chest_close/guild_buy зарегистрированы в SoundManager.
extends Node

func _ready() -> void:
	await get_tree().create_timer(1.2).timeout
	var gm = get_tree().get_first_node_in_group("game_manager")
	gm.current_save_data = load("res://data/save_data.gd").new()
        gm.save_locked = true
	var g: Node = load("res://scenes/lab/lab.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(2.0).timeout
	var codex: Node = CodexOverlay.new()
	g.add_child(codex)
	codex.open()
	await get_tree().create_timer(0.3).timeout
	# последняя вкладка = БЕСТИАРИЙ
	codex._on_tab(codex.PAGES.size() - 1)
	await get_tree().create_timer(0.4).timeout
	var grid: Node = codex._grid
	var cells := 0
	var with_tex := 0
	if grid != null:
		for cell in grid.get_children():
			cells += 1
			for sub in cell.get_children():
				if sub is TextureRect and sub.texture != null:
					with_tex += 1
	print("GRID=", grid != null, " CELLS=", cells, " TEXTURED=", with_tex)
	# звуки: в headless звуковой менеджер может не подняться - проверяем
	# файлы и реестр по скрипту
	var ok_snd := 0
	for k in ["chest_open", "chest_close", "guild_buy"]:
		if ResourceLoader.exists("res://assets/audio/sfx/%s.ogg" % k):
			ok_snd += 1
	var sm = get_tree().get_first_node_in_group("sound_manager")
	if sm != null:
		for k in ["chest_open", "chest_close", "guild_buy"]:
			if sm.ambient_sounds.has(k):
				print("REG=", k)
	print("SFX=", ok_snd, "/3")
	codex.queue_free()
	if grid != null and cells == 26 and with_tex == 26 and ok_snd == 3:
		print("BESTIARY_TEST_OK")
	else:
		print("BESTIARY_TEST_FAIL")
	get_tree().quit()
