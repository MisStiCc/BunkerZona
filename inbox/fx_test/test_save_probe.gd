# inbox/fx_test/test_save_probe.gd
# Диагностика сейвов: расшифровать кандидатов восстановления, показать
# содержимое (мутанты/био/крутки). Ничего не пишет, quit в конце.
extends Node

func _ready() -> void:
	await get_tree().create_timer(0.8).timeout
	var gm = get_tree().get_first_node_in_group("game_manager")
	var dir: String = "user://saves/"
	var files := ["save_0.tres.bak_test", "save_0.tres.bak3", "save_0.tres.bak2",
		"save_1.tres.bak3", "save_1.tres.bak2", "save_0.tres", "save_1.tres"]
	for f in files:
		var p: String = dir + f
		if not FileAccess.file_exists(p):
			print(f, ": MISSING")
			continue
		var s = gm._load_encrypted(p)
		if s == null or not (s is SaveData):
			print(f, ": UNREADABLE")
			continue
		var lab = s.lab_data
		print("%s: mutants=%d bio=%.0f rolls=%d sparks=%d cycle=%d" % [f,
			lab.unlocked_mutants.size(), lab.biomass, lab.gacha_rolls_mutants,
			lab.awaken_sparks, s.campaign_cycle])
	print("PROBE_DONE")
	get_tree().quit()
