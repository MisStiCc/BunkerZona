# inbox/fx_test/test_boss_blink.gd
# Баг 09.11: блинк Туманницы выносил босса к границе карты. Тест: босс на
# спавн-кольце 140 + кайт-блинки от мутантов - обязана остаться в арене.
extends Node
var boss: Node = null

func _ready() -> void:
	var data: Dictionary = BossHuntData.BOSSES.get("tumannitsa", {}).duplicate()
	data["speed"] = 0.0
	boss = BossBase.new()
	add_child(boss)
	boss.setup("tumannitsa", data, 1.0,
		Vector3(140.0, 0.0, 0.0), Vector3(-30.0, 0.0, 0.0))
	# мутант-приманка рядом (чтобы кайт-блинк срабатывал от него)
	var decoy := Node3D.new()
	decoy.add_to_group("mutants")
	decoy.global_position = Vector3(10.0, 0.0, 0.0)
	add_child(decoy)
	# 40 фейковых блинков подряд (как скилл blink): от decoy на 12 м
	var worst: float = 0.0
	for i in range(40):
		var mutants: Array = boss._mutants_in(20.0)
		var away: Vector3 = boss.global_position
		if not mutants.is_empty():
			away = boss.global_position + (boss.global_position - decoy.global_position).normalized() * 12.0
		boss.global_position = Vector3(away.x, boss.global_position.y, away.z)
		boss._clamp_to_arena()
		worst = maxf(worst, Vector2(boss.global_position.x, boss.global_position.z).length())
	print("WORST_RADIUS=", snappedf(worst, 0.1), " (лимит ", BossBase.ARENA_BOUND, ")")
	if worst <= BossBase.ARENA_BOUND + 0.01:
		print("BOSS_BLINK_TEST_OK")
	else:
		print("BOSS_BLINK_TEST_FAIL")
	get_tree().quit()
