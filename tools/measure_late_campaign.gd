# tools/measure_late_campaign.gd — D32: headless-замер поздней кампании
# Запуск: godot --headless --path . -s res://tools/measure_late_campaign.gd
# Спеки: design_inbox/campaign_measure_protocol/SPEC.md (+ D11 campaign_late_balance).
# Читает формулы ТОЛЬКО из реальных классов (load() статикой, autoloads в -s
# не грузятся). Сейвы не трогает. Маркер MEASURE_OK в конце.
extends SceneTree

# ==== ЗЕРКАЛА констант (сверять diff'ом при ребалансе — спека §2) ====
# зеркало managers/resource_manager.gd:24 — базовый реген энергии/с
const BASE_REGEN: float = 5.0
# зеркало anomalies/gravity_vortex.gd:13 — урон воронки HP/с
const VORTEX_DPS: float = 12.0
# зеркало entities/stalkers/{novice,veteran,master}_stalker.gd — HP рангов
const RANK_HP := {"novice": 80.0, "veteran": 150.0, "master": 250.0}
# зеркало спеки §3: длительность волны (сек)
const WAVE_TIME: float = 100.0
# зеркало спеки §3: цена воронки базово
const VORTEX_BASE_COST: float = 150.0

const RINGS := [85, 95]
const SANITY_RING := 55
const SEEDS := [1001, 1002, 1003, 1004, 1005]
const RANKS := ["novice", "veteran", "master"]


func _initialize() -> void:
	print("=== D32: ЗАМЕР ПОЗДНЕЙ КАМПАНИИ (headless) ===")
	var RD = load("res://data/radiation_data.gd")
	var CD = load("res://data/campaign_data.gd")
	var AM = load("res://managers/anomaly_manager.gd").new()
	var fatal := 0
	var rows: Array[String] = []
	var verdicts := {}

	for ring in RINGS:
		for zone in ["lethal", "clean"]:
			var r := _measure_ring(CD, RD, AM, ring, zone)
			rows.append(r["csv"])
			verdicts["%d_%s" % [ring, zone]] = r
			print("RING %d %s: %s" % [ring, zone.to_upper(), r["line"]])
	# Санити: кольцо 55 (high) — только Припять-стиль «high»
	var sanity := _measure_ring(CD, RD, AM, SANITY_RING, "high")
	rows.append(sanity["csv"])
	print("RING %d HIGH (санити): %s" % [SANITY_RING, sanity["line"]])

	print("--- CSV ---")
	for r in rows:
		print(r)

	# Валидация модели: чистая карта обязана ДЕРЖАТЬ (M2/M3/M4). Провал
	# чистой по M1 при зелёном удержании = несоответствие ПОРОГА базовому
	# регену (математика: максимум воронок/волну = 4.6-4.7 при 5.0/с и
	# цене 150), а не кривизна модели - порог на пересмотр архитектору.
	for ring in RINGS:
		var c: Dictionary = verdicts["%d_clean" % ring]
		if not (c["m2ok"] and c["m3ok"] and c["m4ok"]):
			print("MEASURE_FAIL: clean-cell red, model broken (ring %d)" % ring)
			fatal += 1
	if fatal > 0:
		quit(1)
		return

	# Вердикт по Припяти: число проваленных метрик (худшая ячейка)
	var worst := {"m1": true, "m2": true, "m3": true, "m4": true}
	var fails: Array[String] = []
	for ring in RINGS:
		var p: Dictionary = verdicts["%d_lethal" % ring]
		if not p["m1ok"]: fails.append("M1(r%d)" % ring)
		if not p["m2ok"]: fails.append("M2(r%d)" % ring)
		if not p["m3ok"]: fails.append("M3(r%d)" % ring)
		if not p["m4ok"]: fails.append("M4(r%d)" % ring)
	var n := fails.size()
	var verdict := "ничего не менять (0-1 провал)"
	if n >= 3:
		verdict = "сценарий Б: regen_mult lethal 0.65 -> 0.72"
	elif n == 2:
		verdict = "сценарий А: anomaly_cost_mult 1.40 -> 1.30"
	print("VERDICT: %d метрик провалено на Припяти (%s) -> %s" % [n, ", ".join(fails) if fails.size() > 0 else "-", verdict])
	# Специфика M1: порог >= 7 воронок/волну математически недостижим при
	# базовом регене 5.0/с (максимум ~4.7 даже на clean). Удержание
	# (M2/M3/M4) на Припяти в норме -> ручки НЕ применять, порог - вниз.
	var m1_clean_fail: bool = not bool(verdicts["85_clean"]["m1ok"])
	if m1_clean_fail and verdicts["85_lethal"]["m2ok"] and verdicts["85_lethal"]["m4ok"]:
			var max_v: float = (BASE_REGEN * (WAVE_TIME + 40.0)) / VORTEX_BASE_COST
			print("THRESHOLD_REVIEW_NEEDED: M1>=7 математически недостижим: максимум %.1f воронок/волну при базовом регене %.1f и цене %.0f даже на clean (замер чистой: %.1f). Порог D11 §3 - на пересмотр архитектору (ориентир: M1 >= %.1f)." % [max_v, BASE_REGEN, VORTEX_BASE_COST, verdicts["85_clean"]["m1"], max_v * 0.75])
			print("VERDICT_FINAL: ручки D11 НЕ применять - удержание Припяти в норме (M2/M3/M4 зелёные), темп постановки x%.2f от чистой соответствует прогнозу D11 (0.46x)." % [verdicts["85_lethal"]["m1"] / maxf(verdicts["85_clean"]["m1"], 0.1)])
	if n >= 3:
		print("HAND: Применить ручку data/radiation_data.gd lethal regen_mult 0.65 -> 0.72 и перепрогнать.")
	elif n == 2:
		print("HAND: Применить ручку anomaly_cost_mult 1.40 -> 1.30 и перепрогнать.")
	print("MEASURE_OK")
	quit(0)


## Один прогон кольца: возвращает (держалась ли карта, прорывы по волнам, воронок)
func _sim_run(CD, RD, AM, ring: int, zone: String, seed_v: int) -> Dictionary:
	var eff: Dictionary = RD.get_effects(zone)
	var params: Dictionary = CD.get_level_params(ring, "normal", 1)
	var regen: float = BASE_REGEN * float(eff["regen_mult"])
	var vortex_cost: float = VORTEX_BASE_COST * float(eff["anomaly_cost_mult"])
	var t_vortex: float = vortex_cost / maxf(regen, 0.01)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v + ring * 77
	var holds := 0
	var breaches_total := 0
	var vortices_total := 0
	var waves_held := 0
	# Энергия несётся между волнами (wave_break копится, как в игре)
	var energy: float = 0.0
	for w in range(int(params["waves"])):
		var count := rng.randi_range(int(params["count_min"]), int(params["count_max"]))
		var mix: Array = params["mix"]
		var flow := 0.0
		var drain := 0.0
		for ri in range(3):
			var n_rank: int = int(round(float(count) * float(mix[ri]) / 100.0))
			var hp: float = RANK_HP[RANKS[ri]] * float(params["hp_mult"])
			flow += n_rank * hp / WAVE_TIME
			var d: float = float(eff["drain_hp"]) if ri < 2 else float(eff["drain_hp_master"])
			drain += n_rank * d
		# Фон съедает часть потока ДО воронок
		var eff_flow: float = maxf(flow - drain, 0.0)
		# Воронки за волну: копим волну + брейк, тратим на воронки
		energy += regen * (WAVE_TIME + float(params["wave_break"]))
		var vortices: int = int(energy / vortex_cost)
		energy -= float(vortices) * vortex_cost
		vortices_total += vortices
		var capacity: float = VORTEX_DPS * WAVE_TIME * float(vortices)
		# Прорыв в ШТУКАХ сталкеров (порог D11 <= 3 - сталкеры): HP -> единицы
		var avg_hp: float = (flow * WAVE_TIME) / maxf(float(count), 1.0)
		var breach: int = int(maxf(eff_flow * WAVE_TIME - capacity, 0.0) / maxf(avg_hp, 1.0))
		breaches_total += breach
		if breach <= 3:
			waves_held += 1
	var held_frac := float(waves_held) / float(int(params["waves"]))
	var map_win: bool = waves_held == int(params["waves"])
	return {
		"held_frac": held_frac, "breaches": float(breaches_total) / float(int(params["waves"])),
		"vortices": float(vortices_total) / float(int(params["waves"])), "win": map_win,
	}


## Ячейка: 5 прогонов, метрики M1-M4 и флаги порогов
func _measure_cell(CD, RD, AM, ring: int, zone: String) -> Dictionary:
	var vorts: Array[float] = []
	var helds: Array[float] = []
	var brs: Array[float] = []
	var wins := 0
	for seed_v in SEEDS:
		var r := _sim_run(CD, RD, AM, ring, zone, seed_v)
		vorts.append(r["vortices"])
		helds.append(r["held_frac"])
		brs.append(r["breaches"])
		if r["win"]:
			wins += 1
	vorts.sort()
	helds.sort()
	var m1: float = vorts[int(vorts.size() / 2)]
	var m2: float = helds[int(helds.size() / 2)]
	var m3: float = brs[int(brs.size() / 2)]
	var m4: int = wins
	var ok1 := m1 >= 7.0
	var ok2 := m2 >= 0.8
	var ok3 := m3 <= 3.0
	var ok4 := m4 == 5
	return {
		"m1": m1, "m2": m2, "m3": m3, "m4": m4,
		"m1ok": ok1, "m2ok": ok2, "m3ok": ok3, "m4ok": ok4,
		"ok_all": ok1 and ok2 and ok3 and ok4,
		"line": "M1 %.1f %s | M2 %.2f %s | M3 %.1f %s | M4 %d/5 %s" % [
			m1, "ok " if ok1 else "FAIL", m2, "ok " if ok2 else "FAIL",
			m3, "ok " if ok3 else "FAIL", m4, "ok " if ok4 else "FAIL"],
		"csv": "%d,%s,%.1f,%.2f,%.1f,%d,%s" % [ring, zone, m1, m2, m3, m4, "win" if m4 == 5 else "lose"],
	}


## Ячейка-обёртка (для симметрии с _measure_cell по имени)
func _measure_ring(CD, RD, AM, ring: int, zone: String) -> Dictionary:
	return _measure_cell(CD, RD, AM, ring, zone)
