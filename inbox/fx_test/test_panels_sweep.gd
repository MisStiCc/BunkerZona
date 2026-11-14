# inbox/fx_test/test_panels_sweep.gd
# КАДРОВЫЙ ПРОХОД: лаба + все панели/оверлеи, кадр каждой в C:/tmp/panels/.
# Ничего не ломает: сейв под замком, панели открываются/закрываются нодами.
extends Node
var lab: Node = null

const SHOTS := [
	["farm", "FarmPanel"], ["gallery", "GalleryPanel"], ["arena", "ArenaPanel"],
	["gates", "GatesPanel"], ["defense", "DefensePanel"], ["tasks", "TasksPanel"],
]

func _ready() -> void:
	await get_tree().create_timer(1.2).timeout
	DirAccess.make_dir_recursive_absolute("C:/tmp/panels")
	# АКТ 0: экраны вне лабы (отдельные сцены, инстансятся напрямую)
	for pair in [["scene_menu", "res://scenes/ui/main_menu.tscn"],
			["scene_profile", "res://scenes/ui/profile.tscn"],
			["scene_gacha", "res://scenes/ui/gacha.tscn"]]:
		var sc: Node = load(pair[1]).instantiate()
		add_child(sc)
		await get_tree().create_timer(0.6).timeout
		await _shot(pair[0])
		sc.queue_free()
		await get_tree().create_timer(0.2).timeout
	var gm = get_tree().get_first_node_in_group("game_manager")
	gm.current_save_data = load("res://data/save_data.gd").new()
	gm.save_locked = true
	lab = load("res://scenes/lab/lab.tscn").instantiate()
	add_child(lab)
	await get_tree().create_timer(2.2).timeout
	DirAccess.make_dir_recursive_absolute("C:/tmp/panels")
	# убрать перекрывашки: онбординг и календарь входа
	for ch in lab.get_children():
		if ch.get_script() != null and str(ch.get_script().resource_path).ends_with("onboarding_overlay.gd"):
			ch.visible = false
	var cal: Control = lab.get_node_or_null("CalendarPopup")
	if cal != null:
		cal.visible = false
	# календарь ОХОТЫ всплывает сам при смене дня - закрыть
	if lab.get("_hunt_cal") != null and lab._hunt_cal.has_method("close"):
		lab._hunt_cal.close()
	await get_tree().create_timer(0.2).timeout
	# 1) обычные панели-контролы
	for pair in SHOTS:
		var n: Control = lab.get_node_or_null(pair[1])
		if n == null:
			print("SKIP ", pair[0], " (нет узла)")
			continue
		n.visible = true
		await get_tree().create_timer(0.35).timeout
		await _shot("panel_" + pair[0])
		n.visible = false
	# 2) кодовые оверлеи с open()
	# mail
	if lab.has_method("_on_mail_pressed"):
		lab._on_mail_pressed()
		await get_tree().create_timer(0.35).timeout
		await _shot("ov_mail")
		if lab.get("mail_overlay") != null:
			lab.mail_overlay.close()
	if lab.has_method("_on_lab_storage_pressed"):
		lab._on_lab_storage_pressed()
		await get_tree().create_timer(0.35).timeout
		await _shot("ov_storage")
		if lab.get("_storage_panel") != null and lab._storage_panel.has_method("close"):
			lab._storage_panel.close()
	if lab.has_method("_on_hunt_calendar_pressed"):
		lab._on_hunt_calendar_pressed()
		await get_tree().create_timer(0.35).timeout
		await _shot("ov_huntcal")
		if lab.get("_hunt_calendar") != null and lab._hunt_calendar.has_method("close"):
			lab._hunt_calendar.close()
	if lab.has_method("_on_guild_pressed"):
		lab._on_guild_pressed()
		await get_tree().create_timer(0.35).timeout
		await _shot("ov_guild")
		if lab.get("_guild_overlay") != null and lab._guild_overlay.has_method("close"):
			lab._guild_overlay.close()
	if lab.has_method("_on_event_pressed"):
		lab._on_event_pressed()
		await get_tree().create_timer(0.5).timeout
		await _shot("ov_event_hub")
		if lab.get("_event_hub") != null:
			lab._event_hub.queue_free()
	if lab.has_method("_on_codex_pressed"):
		lab._on_codex_pressed()
		await get_tree().create_timer(0.35).timeout
		await _shot("ov_codex")
		if lab.get("_codex") != null and lab._codex.has_method("close"):
			lab._codex.close()
	# 3) сценарные: настройки и магазин
	if lab.has_node("SettingsScreen"):
		lab.get_node("SettingsScreen").visible = true
		await get_tree().create_timer(0.3).timeout
		await _shot("scene_settings")
		lab.get_node("SettingsScreen").visible = false
	if lab.has_node("ShopPanel"):
		lab.get_node("ShopPanel").visible = true
		await get_tree().create_timer(0.3).timeout
		await _shot("scene_shop")
		lab.get_node("ShopPanel").visible = false
	if lab.has_node("ResultPanel"):
		lab.get_node("ResultPanel").visible = true
		await get_tree().create_timer(0.3).timeout
		await _shot("scene_result")
		lab.get_node("ResultPanel").visible = false
	print("SWEEP_DONE")
	get_tree().quit()

func _shot(tag: String) -> void:
	# авто-календарь охоты всплывает с задержкой - гасим перед каждым кадром
	if lab != null and lab.get("_hunt_cal") != null and lab._hunt_cal.visible:
		lab._hunt_cal.close()
		await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("C:/tmp/panels/%s.png" % tag)
	print("SHOT ", tag)
