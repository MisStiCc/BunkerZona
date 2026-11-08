# inbox/fx_test/test_arena_tasks.gd
# Смоук задач сезона арены: 14 строк на вкладке, клейм по таблице
# ArenaTasksData (мут/аном/био + СП), откат значений - сейв не трогаем.
extends Node
var lab: Node = null

func _ready() -> void:
	await get_tree().create_timer(1.2).timeout
	lab = load("res://scenes/lab/lab.tscn").instantiate()
	add_child(lab)
	await get_tree().create_timer(2.0).timeout
	# вкладка ЗАДАЧИ СЕЗОНА (idx 4) + перестроение доски
	lab._arena_tab = 4
	lab._rebuild_arena_panel()
	await get_tree().create_timer(0.3).timeout
	var box: Node = lab._arena_board_box
	var rows: int = box.get_child_count()
	print("ROWS=", rows, " (title + 14 задач ожидается)")
	# клейм новой задачи idx 13 (Отряд из 6 мутантов: аном x5, СП 10)
	var ld = lab.lab_data
	var ano_before: int = ld.gacha_rolls_artifacts
	var sp_before: int = ld.season_points
	var claimed_before: int = ld.arena_season_tasks_claimed.size()
	lab._on_arena_claim("task", 13)
	await get_tree().create_timer(0.3).timeout
	var ok_ano: bool = ld.gacha_rolls_artifacts == ano_before + 5
	var ok_sp: bool = ld.season_points == sp_before + 10
	var ok_mark: bool = bool(ld.arena_season_tasks_claimed.get(13, false))
	var ok_count: bool = ld.arena_season_tasks_claimed.size() == claimed_before + 1
	print("CLAIM_ANO=", ok_ano, " CLAIM_SP=", ok_sp, " CLAIM_MARK=", ok_mark, " CLAIM_COUNT=", ok_count)
	# откат значений (без сейва) - владелец ничего не заметит
	ld.gacha_rolls_artifacts = ano_before
	ld.season_points = sp_before
	ld.arena_season_tasks_claimed.erase(13)
	if rows == 15 and ok_ano and ok_sp and ok_mark and ok_count:
		print("ARENA_TASKS_TEST_OK")
	else:
		print("ARENA_TASKS_TEST_FAIL")
	get_tree().quit()
