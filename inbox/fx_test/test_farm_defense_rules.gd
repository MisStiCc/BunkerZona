# inbox/fx_test/test_farm_defense_rules.gd
# Правила арены + кнопки фермы (2-я итерация 11.11):
# 1) «ПОВЫСИТЬ РАЗОМ» работает автосбором: пустой бак не блокирует, если
#    из фермы собирается корм (can_auto_boost на клоне сейва).
# 2) Оборона = одна пачка: seed из loadout, кап 9, 10-й не влезает.
extends Node

func _ready() -> void:
	await get_tree().create_timer(1.2).timeout
	var gm = get_tree().get_first_node_in_group("game_manager")
	var save = load("res://data/save_data.gd").new()
	gm.current_save_data = save
	gm.save_locked = true
	var lab = gm.get_lab_data()
	# мутанты: цель + корма; копии в ферму
	var muts: Array[String] = ["flesh", "zombie", "snork_mutant", "dog_mutant", "pseudodog",
		"bloodsucker", "poltergeist", "controller_mutant", "chimera", "kremen"]
	lab.unlocked_mutants = muts
	for t in lab.unlocked_mutants:
		lab.farm_copies[t] = 5
	# --- Правило 1 (2-я итерация): кнопка РАБОТАЕТ - автосбор с пустым баком ---
	var rule1_auto: bool = gm.can_auto_boost("flesh")
	print("RULE1 auto-boost possible=", rule1_auto)
	if not rule1_auto:
		var dbg: String = gm.auto_boost("flesh")
		print("RULE1 auto_boost says: ", dbg)
	var lo: Array[String] = ["flesh", "zombie", "snork_mutant", "dog_mutant", "pseudodog",
		"bloodsucker", "poltergeist", "controller_mutant", "chimera"]
	lab.loadout_mutants = lo
	var g: Node = load("res://scenes/lab/lab.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(2.0).timeout
	var rule1_ready: bool = true
	# --- Правило 2: кап 9 ---
	g._arena_tab = 3
	# отрываем панель обороны через лабу
	g._on_defense_open_pressed()
	await get_tree().create_timer(0.4).timeout
	var squad: int = lab.arena_defense_squad.size()
	print("DEFENSE seeded=", squad, " (пачка, макс 9)")
	# снимаем одного и пробуем набрать 10
	lab.arena_defense_squad.clear()
	for t in ["flesh", "zombie", "snork_mutant", "dog_mutant", "pseudodog",
			"bloodsucker", "poltergeist", "controller_mutant", "chimera"]:
		lab.arena_defense_squad.append(t)
	g._rebuild_defense_panel()
	g._on_defense_toggle("kremen")   # 10-й - обязан не влезть
	var rule2_cap: bool = lab.arena_defense_squad.size() == 9 and not lab.arena_defense_squad.has("kremen")
	print("RULE2 cap9 holds=", rule2_cap)
	g.queue_free()
	if rule1_auto and rule1_ready and squad <= 9 and rule2_cap:
		print("FARM_DEFENSE_RULES_OK")
	else:
		print("FARM_DEFENSE_RULES_FAIL")
	get_tree().quit()
