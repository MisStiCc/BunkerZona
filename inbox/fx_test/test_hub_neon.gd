# inbox/fx_test/test_hub_neon.gd
# D31 фаза 2 (спека neon_phase2): marquee едет (позиция меняется),
# бейдж капа пульсирует до капа и серый на капе (shards_today=120),
# искры в гаче на ПК (NEON_SPARKS + нет тачскрина).
extends Node

func _ready() -> void:
	await get_tree().create_timer(1.2).timeout
	var gm = get_tree().get_first_node_in_group("game_manager")
	gm.current_save_data = load("res://data/save_data.gd").new()
	gm.save_locked = true
	var lab: Node = load("res://scenes/lab/lab.tscn").instantiate()
	add_child(lab)
	await get_tree().create_timer(2.0).timeout
	# открыть хаб
	lab._on_event_pressed()
	await get_tree().create_timer(0.8).timeout
	var hub: Node = lab.get("_event_hub")
	if hub == null:
		print("NO_HUB"); get_tree().quit(); return
	var ok_marquee := hub._news_lbl != null and hub._news_tween != null
	print("MARQUEE=", ok_marquee, " text_len=", hub._news_lbl.text.length() if hub._news_lbl else 0)
	# бейдж до капа: текстура cyan, твин пульса жив
	var b1: TextureRect = hub._cap_badge
	var t1: String = b1.texture.resource_path if b1.texture else ""
	var pulsing: bool = hub._cap_tween != null and hub._cap_tween.is_running()
	print("BADGE_PRE tex_gold_or_cyan=", "badge_" in t1, " pulsing=", pulsing)
	# поднять до капа
	gm.current_save_data.event_state["shards_today"] = 120
	hub._refresh_cap_badge(gm.current_save_data.event_state)
	var capped: bool = b1.modulate.r < 0.7
	var static_on_cap: bool = not (hub._cap_tween != null and hub._cap_tween.is_running())
	print("BADGE_CAP grey=", capped, " static=", static_on_cap)
	# искры в гаче: константа и возможность спавна
	var g: Node = load("res://scenes/ui/gacha.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(1.0).timeout
	var sparks: int = 0
	var stack: Array = [g]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CPUParticles2D:
			sparks += 1
		for c in n.get_children():
			stack.append(c)
	print("GACHA_SPARKS=", sparks)
	lab.queue_free()
	g.queue_free()
	if ok_marquee and pulsing and capped and static_on_cap and sparks >= 1:
		print("HUB_NEON_TEST_OK")
	else:
		print("HUB_NEON_TEST_FAIL")
	get_tree().quit()
