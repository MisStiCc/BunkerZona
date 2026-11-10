# inbox/fx_test/hunt_capture_worker.gd
# Работник кадра: ждёт мир охоты, снимает кадр, печатает здоровье сцены.
extends Node

func _ready() -> void:
	await get_tree().create_timer(6.0).timeout
	# дожать старт боя из пережившего узла (сам тест умирает при смене сцены)
	var sc := get_tree().current_scene
	var zone: Node = null
	for n in _all(sc):
		if n.has_method("start_run") and n.get("spawn_manager") != null:
			zone = n
			break
	if zone != null:
		print("AUTO_START zone found")
		zone.start_run()
		await get_tree().create_timer(2.0).timeout
		# поставить мутанта у бункера (кнопка МУТАНТЫ делает то же)
		var bunker: Vector3 = Vector3.ZERO
		var placed: Node = zone.spawn_mutant("zombie", bunker)
		print("PLACE_ZOMBIE=", placed != null, " pos=", placed.global_position if placed else Vector3.INF)
		var placed2: Node = zone.spawn_mutant("dog_mutant", bunker + Vector3(4, 0, 0))
		print("PLACE_DOG=", placed2 != null)
	else:
		print("AUTO_START skipped: ", sc.name if sc else "null")
	await get_tree().create_timer(8.0).timeout
	await _snapshot("hunt_capture_a")
	await get_tree().create_timer(12.0).timeout
	await _snapshot("hunt_capture_b")
	print("CAPTURE_DONE")
	get_tree().quit()


func _snapshot(tag: String) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		print("CAPTURE no camera yet - wait more")
		await get_tree().create_timer(6.0).timeout
		cam = get_viewport().get_camera_3d()
	print("CAPTURE cam=", cam != null)
	if cam != null:
		print("CAM_POS=", cam.global_position)
		# свет и окружение
		var envs := get_tree().get_nodes_in_group("world_environment")
		print("ENV_NODES=", envs.size())
		for e in envs:
			var we := e as WorldEnvironment
			if we and we.environment:
				print("ENV bg_mode=", we.environment.background_mode,
					" fog_enabled=", we.environment.fog_enabled,
					" fog_density=", we.environment.fog_density,
					" fog_height_density=", we.environment.fog_height_density,
					" fog_height=", we.environment.fog_height)
		var lights := 0
		var sun: DirectionalLight3D = null
		for n in _all(get_tree().current_scene):
			if n is DirectionalLight3D:
				lights += 1
				if sun == null:
					sun = n
		print("DIR_LIGHTS=", lights, " sun_energy=", sun.light_energy if sun else -1.0,
			" sun_rot_y=", snappedf(sun.rotation.y, 0.1) if sun else -1.0)
		# сущности
		var muts := get_tree().get_nodes_in_group("mutants")
		var bosses := get_tree().get_nodes_in_group("bosses")
		var stalkers := get_tree().get_nodes_in_group("stalkers")
		print("MUTANTS=", muts.size(), " BOSSES=", bosses.size(), " STALKERS=", stalkers.size())
		if bosses.size() > 0:
			var b = bosses[0]
			print("BOSS_POS=", b.global_position, " vis_in_tree=", b.is_visible_in_tree())
		if muts.size() > 0:
			var m = muts[0]
			print("MUT0_POS=", m.global_position, " vis_in_tree=", m.is_visible_in_tree())
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("C:/tmp/hunt_capture.png")
		img.save_png("C:/tmp/%s.png" % tag)
		print("CAPTURE_SAVED C:/tmp/%s.png" % tag)
	# постэффекты
	var pf := 0
	for n in _all(get_tree().current_scene):
		if n.get_script() and str(n.get_script().resource_path).ends_with("grim_postfx_layer.gd"):
			pf += 1
			if n.has_method("set_strength"):
				print("POSTFX layer found")
	print("POSTFX_LAYERS=", pf)

func _all(root: Node) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out
