# inbox/fx_test/test_wave3.gd
# Волна 3 (8 оригиналов): данные в NEW_ORIGINALS/ROLES/BASE_STATS, модели
# glb на диске, карточки mut_*, гача-пулы содержат виды, спавн-сцена
# резолвится из базы роли.
extends Node

const IDS := ["vagonchik", "zatvor", "plakun", "nastoinik", "plevun", "poluden", "kostrovik", "zvonar"]

func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	var ok_data := 0
	var ok_models := 0
	var ok_cards := 0
	var ok_gray := 0
	var ok_abilities := 0
	var ok_avatars := 0
	var ok_pool := 0
	var ok_loc := 0
	for id in IDS:
		var o: Dictionary = MutantRoles.original_of(id)
		if not o.is_empty() and str(o.get("name_ru", "")) != "":
			ok_data += 1
		if ResourceLoader.exists("res://models/animals/%s_anim.glb" % id):
			ok_models += 1
		if ResourceLoader.exists("res://ui/cards/mut_%s.png" % id):
			ok_cards += 1
		if ResourceLoader.exists("res://ui/cards/gray/mut_%s.png" % id):
			ok_gray += 1
		if ResourceLoader.exists("res://assets/ui/abilities/mutant/%s.png" % id):
			ok_abilities += 1
		if ResourceLoader.exists("res://assets/ui/avatars/avatar_%s.png" % id):
			ok_avatars += 1
		if Loc.t("mu." + id) != "mu." + id:
			ok_loc += 1
	# гача-пулы: вид присутствует в своей редкости
	var pool_ok := {"zvonar": "uncommon", "zatvor": "rare", "plakun": "rare", "kostrovik": "rare",
		"vagonchik": "epic", "nastoinik": "epic", "plevun": "epic", "poluden": "legendary"}
	for id in pool_ok:
		for ent in GachaData.MUTANT_POOL[pool_ok[id]]:
			if str(ent[0]) == id:
				ok_pool += 1
				break
	print("DATA=%d/8 MODELS=%d/8 CARDS=%d/8 GRAY=%d/8 ABIL=%d/8 AVA=%d/8 POOL=%d/8 LOC=%d/8" % [
		ok_data, ok_models, ok_cards, ok_gray, ok_abilities, ok_avatars, ok_pool, ok_loc])
	# имена по type_name
	print("NAME_VAGONCHIK=", Loc.type_name("vagonchik"), " NAME_ZVONAR=", Loc.type_name("zvonar"))
	if ok_data == 8 and ok_models == 8 and ok_cards == 8 and ok_gray == 8 \
			and ok_abilities == 8 and ok_avatars == 8 and ok_pool == 8 and ok_loc == 8:
		print("WAVE3_TEST_OK")
	else:
		print("WAVE3_TEST_FAIL")
	get_tree().quit()
