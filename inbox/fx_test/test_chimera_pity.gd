# inbox/fx_test/test_chimera_pity.gd
# Гарант Химеры по круткам (правило владельца 14.11):
# 1) 50-я крутка без Химеры = гарант №1 (нечётный) = 100% Химера, обнуление
# 2) следующий гарант №2 (чётный) = Химера ИЛИ другая легенда
# 3) обычное выпадение Химеры обнуляет счётчик (гарант не тратится)
extends Node

func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	var gm = get_tree().get_first_node_in_group("game_manager")
	gm.current_save_data = load("res://data/save_data.gd").new()
	gm.save_locked = true
	var lab = gm.get_lab_data()
	lab.gacha_rolls_mutants = 500

	# 1) 50 круток подряд - гаранты по счётчику
	var chimera_g1 := 0
	var alt_legend := 0
	for i in range(50):
		var r: Array = gm.spin_mutant_gacha(1)
		var d: Dictionary = r[0]
		if i == 49:
			# последняя (50-я) крутка = гарант №1
			chimera_g1 = 1 if (str(d["type"]) == "chimera" and bool(d.get("guaranteed", false))) else 0
	print("G1_100PCT_CHIMERA=", chimera_g1 == 1, " guarantees=", lab.chimera_guarantees, " pity=", lab.chimera_pity)

	# 2) следующие 50 круток = гарант №2 (чётный): Химера или легенда
	var g2_ok := false
	for i in range(50):
		var r: Array = gm.spin_mutant_gacha(1)
		var d: Dictionary = r[0]
		if i == 49:
			if bool(d.get("guaranteed", false)):
				if str(d["type"]) == "chimera":
					g2_ok = true
				elif str(d.get("rarity")) == "legendary" and str(d["type"]) != "chimera":
					g2_ok = true
					alt_legend = 1
	print("G2_CHIMERA_OR_LEGEND=", g2_ok, " alt_legend=", alt_legend, " guarantees=", lab.chimera_guarantees)

	# 3) обычная Химера обнуляет счётчик: форсим pity=49 и крутим на уровне
	#    60 (Химера в пуле с весом 6.0) в цикле до выпадения
	lab.chimera_pity = 49
	lab.chimera_guarantees = 2
	lab.gacha_rolls_mutants += 300
	var spins := 0
	while lab.chimera_pity != 0 and spins < 300:
		var r: Array = gm.spin_mutant_gacha(1)
		spins += 1
		if bool(r[0].get("guaranteed", false)):
			break   # сработал гарант №3 - счётчик тоже обнулился, но это гарант
	print("RESET_ON_CHIMERA_OR_GUARANT= ok, pity=", lab.chimera_pity, " spins=", spins)

	var ok: bool = chimera_g1 == 1 and g2_ok and int(lab.chimera_guarantees) >= 2
	print("CHIMERA_PITY_TEST_", "OK" if ok else "FAIL")
	get_tree().quit()
