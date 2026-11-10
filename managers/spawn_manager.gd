# managers/spawn_manager.gd
extends Node
class_name SpawnManager

## Менеджер спавна - управляет сталкерами и мутантами

signal wave_started(wave_number: int, count: int)
signal wave_ended(wave_number: int, survivors: int)
signal break_started(wave_number: int, break_duration: float)
signal all_waves_cleared
signal stalker_spawned(stalker: Node, stalker_type: String)
signal mutant_spawned(mutant: Node, mutant_type: String)
signal stalker_died(stalker: Node, biomass_returned: float)
## v0.30.0: синергия мутантов впервые стала активной (баннер в HUD)
signal synergy_activated(synergy: Dictionary)

# Параметры спавна
@export var max_waves: int = 3
@export var wave_break: float = 45.0

# Кнопка «вызвать волну» (выживание): размер последней волны, киллы на её
# старте и флаг живой передышки (для гейта "перебей больше половины")
var wave_spawned: int = 0
var _wave_kill_base: int = 0
var _break_pending: bool = false
@export var min_stalkers_per_wave: int = 12
@export var max_stalkers_per_wave: int = 24
@export var spawn_radius: float = 120.0
@export var min_spawn_distance: float = 70.0

# События Зоны (v0.28.0): добавка сталкеров к каждой волне
var crowd_bonus: int = 0

# Сцены сталкеров
var stalker_scenes: Dictionary = {
        "novice": null,
        "veteran": null,
        "master": null
}

# Сцены мутантов
var mutant_scenes: Dictionary = {}

# Стоимость мутантов
var mutant_costs: Dictionary = {
        "dog_mutant": 15.0,
        "flesh": 15.0,
        "snork_mutant": 25.0,
        "pseudodog": 25.0,
        "controller_mutant": 40.0,
        "poltergeist": 40.0,
        "bloodsucker": 50.0,
        "chimera": 75.0,
        "pseudogiant": 75.0,
        "zombie": 10.0,
        # Эксклюзивы Чёрного ящика (цены для прямых спавнов; HUD списывает цену базы)
        "alpha_pseudodog": 32.0, "ash_snork": 30.0, "obsidian_controller": 55.0,
        # v0.30.0 «ЗОНА МУТИРУЕТ»: варианты (HUD списывает цену базы, тут — прямые спавны)
        "dvoroviy_pes": 18.0, "tuhlaya_plot": 18.0, # D20: пачки
        "mohovik": 120.0, "tsveten": 150.0, "zhivitsa": 180.0,
        "zaveden": 140.0, "vikhor": 120.0, "shorokh": 130.0,
        "leden": 100.0, "guden": 160.0,
        "gniloy_zombie": 12.0, "brodyashiy_snork": 30.0,
        "besheniy_pes": 22.0, "tolstaya_plot": 22.0,
        "lutiy_pseudodog": 32.0, "mercayushiy_poltergeist": 50.0,
        "nochnoy_krovosos": 65.0, "psi_controller": 55.0,
        "krovaviy_snork": 35.0, "ten_pseudodog": 32.0,
        "crimson_chimera": 150.0, "obsidian_titan": 150.0
}

# Возврат биомассы за сталкеров
var stalker_biomass_returns: Dictionary = {
        "novice": 16.0,
        "veteran": 30.0,
        "master": 60.0
}

# Множители из лаборатории
var health_multiplier: float = 1.0
var damage_multiplier: float = 1.0
var cost_multiplier: float = 1.0

# Звёздность мутантов (тип -> звёзды 1-5): статы и подпись спавнящихся
var mutant_stars: Dictionary = {}
# D18: шаги Прорыва (вид -> 0..5) - множитель статов сверх 5★
var mutant_awakens: Dictionary = {}

# D20 синергии пачек: хил/радиус аур/урон мутантов (считает ZoneController)
var synergy_heal_mult: float = 1.0
var synergy_radius_mult: float = 1.0
var synergy_mut_dmg_mult: float = 1.0

# Активные объекты
var active_stalkers: Array[Node] = []
var active_mutants: Array[Node] = []

# Состояние
var current_wave: int = 0
var is_spawning: bool = false
var is_active: bool = true
var _difficulty: float = 1.0

# Кампания: весовой состав рангов [новички, ветераны, мастера] в процентах.
# Пустой словарь = старое поведение (пороги по _difficulty)
var rank_weights: Dictionary = {}
var elite_share: float = 0.0
# Кампания: множители статов спавнящихся сталкеров
var campaign_hp_mult: float = 1.0
var campaign_damage_mult: float = 1.0
var campaign_speed_mult: float = 1.0

# Выживание: волны бесконечны, параметры каждой волны обновляет ZoneController
var endless_mode: bool = false

# Врата Припяти (D9): выживание на большой карте спавнит сталкеров из
# районных точек города, а не кольцом вокруг Монолита. Точки (мировые)
# заполняет ZoneController при старте забега через latlon_to_world.
var gate_mode: bool = false
var gate_points: Array[Vector3] = []

# Статистика
var _stalkers_killed: int = 0
var _artifacts_stolen: int = 0
var _mutants_spawned: int = 0

# Кеш для монолита
var _last_monolith_check: float = 0.0
var _cached_monolith: Node = null
const MONOLITH_CACHE_TIME: float = 1.0

# Для предотвращения спавна в одной точке
var _last_spawn_positions: Array[Vector3] = []
# Наградные мутанты (гача/вехи выживания): спавнятся бесплатно у монолита на старте волны
var reward_mutants: Array[String] = []
const MIN_SPAWN_DISTANCE_BETWEEN_STALKERS: float = 10.0

# ВЫСОТА СПАВНА - origin тела сталкера на 1.8 над землёй
# (капсула высотой 1.8 со смещением -0.9 в base_stalker.tscn занимает диапазон
# origin-1.8 .. origin, поэтому на земле Y=0 origin тела = 1.8)
const SPAWN_HEIGHT: float = 1.8


func _ready():
        add_to_group("spawn_manager")
        
        # Заполняем сцены мутантов
        mutant_scenes = {
                "dog_mutant": preload("res://entities/mutants/dog_mutant.tscn"),
                "flesh": preload("res://entities/mutants/flesh.tscn"),
                "snork_mutant": preload("res://entities/mutants/snork_mutant.tscn"),
                "pseudodog": preload("res://entities/mutants/pseudodog.tscn"),
                "controller_mutant": preload("res://entities/mutants/controller_mutant.tscn"),
                "poltergeist": preload("res://entities/mutants/poltergeist.tscn"),
                "bloodsucker": preload("res://entities/mutants/bloodsucker.tscn"),
                "chimera": preload("res://entities/mutants/chimera.tscn"),
                "pseudogiant": preload("res://entities/mutants/pseudogiant.tscn"),
                "zombie": preload("res://entities/mutants/zombie.tscn")
        }

        # D20 «ПАЧКИ»: новые виды поддержки - сцена базовой модели
        for ns_id in MutantRoles.NEW_SPECIES:
                var ns_base: String = str(MutantRoles.NEW_SPECIES[ns_id]["base"])
                if mutant_scenes.has(ns_base) and not mutant_scenes.has(ns_id):
                        mutant_scenes[ns_id] = mutant_scenes[ns_base]

        # Задача 43: оригиналы - сцена спавна по базу роли (модель подменяет
        # Model: 3D совпадает с карточкой)
        for o_id in MutantRoles.NEW_ORIGINALS:
                var o_scene: String = str(MutantRoles.NEW_ORIGINALS[o_id]["scene"])
                if mutant_scenes.has(o_scene) and not mutant_scenes.has(o_id):
                        mutant_scenes[o_id] = mutant_scenes[o_scene]

        # Эксклюзивы Чёрного ящика: тип -> сцена-основа (вариант окраса/статов).
        # Отдельные модели художника позже заменят сцену по ключу base.
        for ex in GachaData.EXCLUSIVE_MUTANTS:
                var base_type: String = str(ex["base"])
                if mutant_scenes.has(base_type) and not mutant_scenes.has(str(ex["type"])):
                        mutant_scenes[str(ex["type"])] = mutant_scenes[base_type]
        
        # print("SpawnManager инициализирован")


## Фит модели оригинала (волны 2/3): ригы приходят с разным origin -
## Искроплюй парил на метр, Полуденник был 10 м. Низ на землю, центр XZ
## в ноль, высота по роли (ТАНК крупнее).
func _fit_original_model(model: Node3D, role: String) -> void:
        var first := true
        var box := AABB()
        for mi in _mesh_aabbs(model, Transform3D.IDENTITY):
                if first:
                        box = mi
                        first = false
                else:
                        box = box.merge(mi)
        if first or box.size.y <= 0.01:
                return
        var target_h := 3.2 if role == "TANK" else 2.4
        var sc: float = clampf(target_h / box.size.y, 0.4, 2.5)
        model.scale = Vector3(sc, sc, sc)
        var cx: float = (box.position.x + box.end.x) * 0.5
        var cz: float = (box.position.z + box.end.z) * 0.5
        model.position = Vector3(-cx * sc, -box.position.y * sc, -cz * sc)


## Собрать мировые AABB всех мешей узла (без дерева сцены)
func _mesh_aabbs(n: Node, xf: Transform3D) -> Array:
        var out := []
        var cur := xf
        if n is Node3D:
                cur = xf * (n as Node3D).transform
        if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
                out.append(cur * (n as MeshInstance3D).get_aabb())
        for c in n.get_children():
                out.append_array(_mesh_aabbs(c, cur))
        return out


func _get_monolith() -> Node:
        var current_time = Time.get_ticks_msec() / 1000.0
        if current_time - _last_monolith_check > MONOLITH_CACHE_TIME or not is_instance_valid(_cached_monolith):
                _cached_monolith = get_tree().get_first_node_in_group("monolith")
                _last_monolith_check = current_time
        return _cached_monolith


# ==================== УПРАВЛЕНИЕ ====================

func start_spawning():
        is_active = true
        await get_tree().create_timer(1.0).timeout
        if not is_active:
                return
        _start_wave()
        # print("Спавн сталкеров запущен")


func stop_spawning():
        is_active = false
        # print("Спавн сталкеров остановлен")


func force_wave():
        if is_active and not is_spawning:
                _start_wave()


## Кнопка «вызвать волну»: в передышке и убито БОЛЬШЕ ПОЛОВИНЫ волны
func can_force_wave() -> bool:
        if not is_active or is_spawning or not _break_pending:
                return false
        var killed_in_wave: int = _stalkers_killed - _wave_kill_base
        return wave_spawned > 0 and killed_in_wave * 2 > wave_spawned


## Досрочный вызов: гасим флаг передышки (спящее ожидание проснётся и выйдет)
func force_next_wave() -> bool:
        if not can_force_wave():
                return false
        _break_pending = false
        _start_wave()
        return true


func set_difficulty(difficulty: float):
        _difficulty = difficulty
        # print("Сложность спавна: " + str(difficulty))


# ==================== ВОЛНЫ СТАЛКЕРОВ ====================

func _start_wave():
        if is_spawning or not is_active:
                return

        # В выживании волны не кончаются
        if not endless_mode and current_wave >= max_waves:
                return

        is_spawning = true
        current_wave += 1
        _break_pending = false
        _wave_kill_base = _stalkers_killed

        _spawn_reward_mutants()

        var stalkers_to_spawn = _calculate_stalker_count()
        # D28 мутации: рой (+15%) и элита (каждый 5-й - мастер)
        var mut_swarm := _has_mutation("m_swarm")
        var mut_elite := _has_mutation("m_elite")
        if mut_swarm:
                stalkers_to_spawn = int(ceil(stalkers_to_spawn * 1.15))
        var elite_every := 5 if mut_elite else 0
        # D20 ЭХО: волновой пул растёт с числом доп. рубежей
        var fronts: Array[Vector3] = []
        var zc_echo = get_tree().get_first_node_in_group("zone_controller")
        if zc_echo and "echo_fronts" in zc_echo:
                fronts = zc_echo.echo_fronts
        if not fronts.is_empty():
                stalkers_to_spawn = int(ceil(stalkers_to_spawn * (1.0 + 0.5 * fronts.size())))
        wave_started.emit(current_wave, stalkers_to_spawn)
        # print("Волна " + str(current_wave) + " начата, сталкеров: " + str(stalkers_to_spawn))

        var spawned = 0
        var spawned_total: int = _stalkers_killed + spawned
        for i in range(stalkers_to_spawn):
                var forced_master := mut_elite and ((spawned_total + i + 1) % elite_every == 0)
                if _spawn_stalker(forced_master):
                        spawned += 1
                await get_tree().create_timer(0.3).timeout

        is_spawning = false
        wave_spawned = spawned
        wave_ended.emit(current_wave, spawned)
        # print("Волна " + str(current_wave) + " завершена, создано: " + str(spawned))

        if not endless_mode and current_wave >= max_waves:
                _watch_field_clear()
        else:
                _schedule_next_wave()


func _schedule_next_wave():
        """Пауза между волнами, затем следующая волна"""
        if not is_active:
                return
        break_started.emit(current_wave, wave_break)
        _break_pending = true
        # print("Пауза между волнами: " + str(wave_break) + " с. Следующая волна: " + str(current_wave + 1))
        await get_tree().create_timer(wave_break).timeout
        if not is_active or not _break_pending:
                return
        _start_wave()


func _watch_field_clear():
        """Последняя волна заспавнена: победа, когда игрок перебьёт всех сталкеров"""
        while is_active and get_stalker_count() > 0:
                await get_tree().create_timer(1.0).timeout
        if is_active:
                # print("Все волны отбиты, сталкеров не осталось!")
                all_waves_cleared.emit()


func queue_reward_mutant(mutant_type: String):
        """Наградный мутант (гача/веха): бесплатно вступит в бой на старте волны"""
        reward_mutants.append(mutant_type)
        # print("SpawnManager: награда - ", mutant_type, " вступит в бой со следующей волной")


func _spawn_reward_mutants():
        while not reward_mutants.is_empty():
                var type: String = reward_mutants.pop_front()
                var angle = randf() * TAU
                var dist = randf_range(45.0, 70.0)
                var ray = PhysicsRayQueryParameters3D.create(
                        Vector3(cos(angle) * dist, 30.0, sin(angle) * dist),
                        Vector3(cos(angle) * dist, -30.0, sin(angle) * dist), 1)
                var hit = get_viewport().get_world_3d().direct_space_state.intersect_ray(ray)
                var pos = hit.get("position", Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)) + Vector3(0, 1.8, 0)
                var mutant = spawn_mutant(type, pos, 0.0)
                if mutant:
                        pass
                        # print("SpawnManager: наградный мутант вступил в бой: ", type)


## D28: активна ли мутация (кэш из zone_controller)
func _has_mutation(id: String) -> bool:
        var zc = get_tree().get_first_node_in_group("zone_controller")
        if zc and zc.get("_active_mutations") != null:
                return zc._active_mutations.has(id)
        return false


func _calculate_stalker_count() -> int:
        var base = randi_range(min_stalkers_per_wave, max_stalkers_per_wave)
        if crowd_bonus != 0:
                base += crowd_bonus
        base = maxi(base, 1)
        return ceil(base * _difficulty)


## Активные врата текущей волны (D9): число по SurvivalData.gates_for_wave,
## стартовая врата детерминированно сдвигается по волне
func _active_gates() -> Array:
        if gate_points.size() == 0:
                return []
        var n: int = mini(SurvivalData.gates_for_wave(current_wave), gate_points.size())
        var start: int = SurvivalData.gates_start_index(current_wave) % gate_points.size()
        var gates: Array = []
        for i in range(n):
                gates.append(gate_points[(start + i) % gate_points.size()])
        return gates


var _spawn_counter: int = 0


## Спавн сталкера в конкретной точке (Эхо-рубежи) - та же логика рангов/бафов
func _spawn_stalker_at(pos: Vector3) -> bool:
        var scene = _get_stalker_scene_by_difficulty()
        if not scene:
                return false
        var stalker = scene.instantiate()
        stalker.position = pos
        get_tree().current_scene.add_child(stalker)
        if campaign_hp_mult != 1.0 or campaign_damage_mult != 1.0 or campaign_speed_mult != 1.0:
                if stalker.has_method("apply_campaign_scaling"):
                        stalker.apply_campaign_scaling(campaign_hp_mult, campaign_damage_mult, campaign_speed_mult)
        if elite_share > 0.0 and randf() < elite_share and stalker.has_method("promote_elite"):
                stalker.promote_elite()
        active_stalkers.append(stalker)
        stalker_spawned.emit(stalker)
        return true


func _spawn_stalker(forced_master: bool = false) -> bool:
        var scene = _get_stalker_scene_by_difficulty()
        # D28 ЭЛИТА: каждый N-й - мастер независимо от сложности
        if forced_master and stalker_scenes.has("master"):
                scene = stalker_scenes.get("master")
        if not scene:
                # print("Нет сцены для сталкера")
                return false
        
        var pos = _get_spawn_position()
        # D20 ЭХО: сталкеры распределяются по рубежам (поровну, с джиттером)
        var zc_echo2 = get_tree().get_first_node_in_group("zone_controller")
        if zc_echo2 and "echo_fronts" in zc_echo2 and not zc_echo2.echo_fronts.is_empty():
                var front: Vector3 = zc_echo2.echo_fronts[_spawn_counter % zc_echo2.echo_fronts.size()]
                var ang := randf() * TAU
                var dd := randf_range(14.0, 30.0)
                pos = Vector3(front.x + cos(ang) * dd, 0, front.z + sin(ang) * dd)
                var pm3 = get_tree().get_first_node_in_group("terrain_generator")
                if pm3 and pm3.has_method("get_terrain_height"):
                        pos.y = pm3.get_terrain_height(pos.x, pos.z) + 1.8
                _spawn_counter += 1
                return _spawn_stalker_at(pos)
        if pos == Vector3.ZERO:
                pos = _get_fallback_spawn_position()
                if pos == Vector3.ZERO:
                        # print("Не удалось найти позицию для спавна")
                        return false
        
        var stalker = scene.instantiate()
        stalker.position = pos

        get_tree().current_scene.add_child(stalker)

        # Масштабирование кампании: после add_child - статы задаёт _ready() ранга
        if campaign_hp_mult != 1.0 or campaign_damage_mult != 1.0 or campaign_speed_mult != 1.0:
                if stalker.has_method("apply_campaign_scaling"):
                        stalker.apply_campaign_scaling(campaign_hp_mult, campaign_damage_mult, campaign_speed_mult)

        # Элита Стражей (25/50/75/100): часть отряда получает метку и бафф
        if elite_share > 0.0 and randf() < elite_share and stalker.has_method("promote_elite"):
                stalker.promote_elite()

        var monolith = _get_monolith()
        if monolith:
                var dir = (monolith.global_position - pos).normalized()
                stalker.look_at(pos + dir, Vector3.UP)
        
        if stalker.has_signal("died"):
                stalker.died.connect(_on_stalker_died)
                if stalker.has_signal("escaped_map"):
                                stalker.escaped_map.connect(_on_stalker_escaped)
        
        active_stalkers.append(stalker)
        
        # D28 ПАНЦИРИ: стартовый щит 25% макс ХП (снимается первым уроном)
        if _has_mutation("m_shield") and stalker.has_method("set_meta"):
                stalker.set_meta("mutation_shield", int(stalker.max_health * 0.25) if "max_health" in stalker else 25)
        
        var stalker_type = "novice"
        if scene == stalker_scenes.get("veteran"):
                stalker_type = "veteran"
        elif scene == stalker_scenes.get("master"):
                stalker_type = "master"
        
        stalker_spawned.emit(stalker, stalker_type)
        # print("Сталкер заспавнен: " + stalker_type + " на позиции " + str(pos))
        
        return true


func _get_stalker_scene_by_difficulty() -> PackedScene:
        # Кампания: состав рангов задаётся весами уровня, а не порогами сложности
        if not rank_weights.is_empty():
                return _get_stalker_scene_by_weights()

        var rand_val = randf()

        if _difficulty < 1.2:
                if rand_val < 0.6: return stalker_scenes.get("novice")
                elif rand_val < 0.9: return stalker_scenes.get("veteran")
                else: return stalker_scenes.get("master")
        elif _difficulty < 1.5:
                if rand_val < 0.4: return stalker_scenes.get("novice")
                elif rand_val < 0.8: return stalker_scenes.get("veteran")
                else: return stalker_scenes.get("master")
        elif _difficulty < 2.0:
                if rand_val < 0.3: return stalker_scenes.get("novice")
                elif rand_val < 0.7: return stalker_scenes.get("veteran")
                else: return stalker_scenes.get("master")
        else:
                if rand_val < 0.2: return stalker_scenes.get("novice")
                elif rand_val < 0.6: return stalker_scenes.get("veteran")
                else: return stalker_scenes.get("master")


func _get_stalker_scene_by_weights() -> PackedScene:
        var novice: float = float(rank_weights.get("novice", 0.0))
        var veteran: float = float(rank_weights.get("veteran", 0.0))
        var master: float = float(rank_weights.get("master", 0.0))
        var total: float = novice + veteran + master

        if total <= 0.0:
                return stalker_scenes.get("novice")

        var roll: float = randf() * total
        if roll < novice:
                return stalker_scenes.get("novice")
        elif roll < novice + veteran:
                return stalker_scenes.get("veteran")
        return stalker_scenes.get("master")


func _get_spawn_position() -> Vector3:
        var monolith = _get_monolith()
        if not monolith:
                return Vector3.ZERO
        
        var gates: Array = _active_gates()
        for attempt in range(20):
                var angle = randf() * TAU
                var distance = min_spawn_distance + randf() * (spawn_radius - min_spawn_distance)
                var origin: Vector3 = monolith.global_position
                # Врата Припяти (D9): точка врат + джиттер вместо кольца вокруг монолита
                if gate_mode and not gates.is_empty():
                        origin = gates[randi() % gates.size()]
                        distance = randf() * SurvivalData.GATE_JITTER
                var pos = origin + Vector3(cos(angle) * distance, 100, sin(angle) * distance)
                
                var space = get_viewport().get_world_3d().direct_space_state
                var query = PhysicsRayQueryParameters3D.new()
                query.from = pos
                query.to = pos + Vector3(0, -200, 0)
                query.collision_mask = 1
                query.hit_from_inside = true
                
                var result = space.intersect_ray(query)
                if result:
                        # СТАЛКЕР НА ВЫСОТЕ SPAWN_HEIGHT НАД РЕЛЬЕФОМ
                        var ground_pos = Vector3(result.position.x, result.position.y + SPAWN_HEIGHT, result.position.z)
                        
                        var too_close = false
                        for existing_pos in _last_spawn_positions:
                                if ground_pos.distance_to(existing_pos) < MIN_SPAWN_DISTANCE_BETWEEN_STALKERS:
                                        too_close = true
                                        break
                        
                        if not too_close:
                                _last_spawn_positions.append(ground_pos)
                                if _last_spawn_positions.size() > 10:
                                        _last_spawn_positions.pop_front()
                                return ground_pos
        
        return Vector3.ZERO


func _get_fallback_spawn_position() -> Vector3:
        var monolith = _get_monolith()
        if not monolith:
                return Vector3.ZERO
        
        for angle_offset in range(0, 8):
                var angle = (randf() + angle_offset) * TAU / 4
                var distance = min_spawn_distance + 5.0
                var pos = monolith.global_position + Vector3(cos(angle) * distance, 100, sin(angle) * distance)
                
                var space = get_viewport().get_world_3d().direct_space_state
                var query = PhysicsRayQueryParameters3D.new()
                query.from = pos
                query.to = pos + Vector3(0, -200, 0)
                query.collision_mask = 1
                
                var result = space.intersect_ray(query)
                if result:
                        var ground_pos = Vector3(result.position.x, result.position.y + SPAWN_HEIGHT, result.position.z)
                        
                        var too_close = false
                        for existing_pos in _last_spawn_positions:
                                if ground_pos.distance_to(existing_pos) < MIN_SPAWN_DISTANCE_BETWEEN_STALKERS:
                                        too_close = true
                                        break
                        
                        if not too_close:
                                _last_spawn_positions.append(ground_pos)
                                if _last_spawn_positions.size() > 10:
                                        _last_spawn_positions.pop_front()
                                return ground_pos
        
        for i in range(5):
                var fallback_pos = monolith.global_position + Vector3(10 + i * 5, 0, 10 + i * 5)
                return Vector3(fallback_pos.x, SPAWN_HEIGHT, fallback_pos.z)
        
        return Vector3(monolith.global_position.x, SPAWN_HEIGHT, monolith.global_position.z)


## Ушёл за границу карты: снимаем с учёта БЕЗ килла и награды
func _on_stalker_escaped(stalker: Node):
        if stalker in active_stalkers:
                active_stalkers.erase(stalker)


func _on_stalker_died(stalker: Node):
        if stalker in active_stalkers:
                active_stalkers.erase(stalker)
        
        var return_value = 8.0
        if stalker.has_method("get_stalker_type"):
                var stalker_type = stalker.get_stalker_type()
                return_value = stalker_biomass_returns.get(stalker_type, 8.0)
        if _has_mutation("m_greed"):
                return_value *= 0.8
        
        _stalkers_killed += 1
        
        stalker_died.emit(stalker, return_value)
        # (лог отключён)
        # Биомассу начисляет BaseStalker._on_died -> ZoneController.on_stalker_died


# ==================== МУТАНТЫ ====================

func spawn_mutant(mutant_type: String, position: Vector3, _biomass_cost: float, stars_for: String = "") -> Node:
        if not mutant_scenes.has(mutant_type):
                # print("Неизвестный тип мутанта: " + mutant_type)
                return null
        
        var scene = mutant_scenes[mutant_type]
        if not scene:
                # print("Сцена не найдена для мутанта: " + mutant_type)
                return null
        
        var mutant = scene.instantiate()
        # Спавн не за периметром Зоны
        position.x = clampf(position.x, -Helpers.WORLD_LIMIT, Helpers.WORLD_LIMIT)
        position.z = clampf(position.z, -Helpers.WORLD_LIMIT, Helpers.WORLD_LIMIT)
        mutant.position = position
        
        # Звёздность типа: множитель статов + уровень для подписи
        var star_key: String = stars_for if not stars_for.is_empty() else mutant_type
        var stars := maxi(int(mutant_stars.get(star_key, 1)), 1)
        var awaken := int(mutant_awakens.get(star_key, 0))
        var star_mult := LabData.get_star_stat_mult(stars, awaken)
        if stars + awaken > 1 and mutant.has_method("set_star_level"):
                mutant.set_star_level(mini(stars + awaken, LabData.AWAKEN_MAX))
        
        var hp_mult := health_multiplier * star_mult
        var dmg_mult := damage_multiplier * star_mult * synergy_mut_dmg_mult
        # D21 перк гильдии: +1% HP мутантов за уровень гильдии (кап +10%)
        var zc_g = get_tree().get_first_node_in_group("zone_controller")
        if zc_g and zc_g.get("current_save_data") != null and zc_g.current_save_data != null:
                hp_mult *= (1.0 + GuildSys.perk_hp_bonus(GuildSys.ensure(zc_g.current_save_data)))
        var ex: Dictionary = GachaData.get_exclusive(mutant_type)
        if not ex.is_empty():
                hp_mult *= float(ex.get("hp", 1.0))
                dmg_mult *= float(ex.get("dmg", 1.0))
        if hp_mult != 1.0 and mutant.has_method("set_health_multiplier"):
                mutant.set_health_multiplier(hp_mult)
        if dmg_mult != 1.0 and mutant.has_method("set_damage_multiplier"):
                mutant.set_damage_multiplier(dmg_mult)
        
        # Задача 43: оригиналы - собственная анимированная модель вместо базы
        var orig: Dictionary = MutantRoles.original_of(mutant_type)
        if not orig.is_empty():
                var o_model_path := "res://models/animals/%s_anim.glb" % mutant_type
                if ResourceLoader.exists(o_model_path) and mutant.has_method("apply_exclusive_variant"):
                        var o_model: Node3D = (load(o_model_path) as PackedScene).instantiate()
                        o_model.name = "Model"
                        var old_m: Node = mutant.get_node_or_null("Model")
                        if old_m:
                                        old_m.queue_free()
                        mutant.add_child(o_model)
                        _fit_original_model(o_model, str(orig.get("role", "DMG")))
                if mutant.has_method("apply_exclusive_variant"):
                        mutant.apply_exclusive_variant(mutant_type, str(orig.get("name_ru", mutant_type)), Color(1, 1, 1), float(orig.get("speed", 1.0)))
                if mutant.has_method("set_health_multiplier") and float(orig.get("hp", 1.0)) != 1.0:
                        mutant.set_health_multiplier(hp_mult * float(orig["hp"]))
                if mutant.has_method("set_damage_multiplier") and float(orig.get("dmg", 1.0)) != 1.0:
                        mutant.set_damage_multiplier(dmg_mult * float(orig["dmg"]))

        # D20: новые виды поддержки - тинт/имя/статы/аура
        var ns: Dictionary = MutantRoles.species_of(mutant_type)
        if not ns.is_empty():
                if mutant.has_method("set_health_multiplier"):
                        mutant.set_health_multiplier(hp_mult * float(ns.get("hp", 1.0)))
                if mutant.has_method("set_damage_multiplier"):
                        # dmg_mult уже со звёздами/синергией - вид умножает, не перезатирает
                        mutant.set_damage_multiplier(dmg_mult * float(ns.get("dmg", 1.0)))
                var t_ns: Array = ns.get("tint", [1.0, 1.0, 1.0])
                if mutant.has_method("apply_exclusive_variant"):
                        mutant.apply_exclusive_variant(
                                mutant_type, str(ns.get("name_ru", mutant_type)),
                                Color(float(t_ns[0]), float(t_ns[1]), float(t_ns[2])),
                                float(ns.get("speed", 1.0)))
                var aura_node := AuraComponent.new()
                mutant.add_child(aura_node)
                aura_node.setup(mutant, MutantRoles.AURAS.get(mutant_type, {}))
                mutant.set_meta("aura_heal_mult", synergy_heal_mult)
                mutant.set_meta("aura_radius_mult", synergy_radius_mult)

        if not ex.is_empty() and mutant.has_method("apply_exclusive_variant"):
                var t: Array = ex.get("tint", [1.0, 1.0, 1.0])
                var tint := Color(float(t[0]), float(t[1]), float(t[2]))
                var accent := Color(str(ex.get("accent", "ffffff")))
                mutant.apply_exclusive_variant(
                        mutant_type, str(ex.get("label", "")), tint,
                        float(ex.get("speed", 1.0)), accent)
        
        get_tree().current_scene.add_child(mutant)
        active_mutants.append(mutant)
        _mutants_spawned += 1
        
        mutant_spawned.emit(mutant, mutant_type)
        _apply_synergies_for(mutant, mutant_type)
        var _star_note := " [%d★ x%.1f]" % [stars, star_mult] if stars > 1 else ""
        # print("Мутант заспавнен: " + mutant_type + " на позиции " + str(position) + star_note)
        
        return mutant


# ==================== СИНЕРГИИ МУТАНТОВ (v0.30.0 «ЗОНА МУТИРУЕТ») ====================

## Активные синергии вешаются на ВСЕХ, кто ещё их не получал (мета syn_applied
## делает операцию идемпотентной), баннер — только при ПЕРВОЙ активации.
## Баф живёт до смерти мутанта, распад пары не отбирает уже выданное.

func _alive_mutant_types() -> Dictionary:
        var types: Dictionary = {}
        for m in active_mutants:
                if is_instance_valid(m) and not m.is_queued_for_deletion():
                        var t := str(m.get_meta("syn_type", m.get("mutant_type") if "mutant_type" in m else ""))
                        if not t.is_empty():
                                types[t] = int(types.get(t, 0)) + 1
        return types


func _apply_synergies_for(new_mutant: Node, new_type: String) -> void:
        new_mutant.set_meta("syn_type", new_type)
        var alive := _alive_mutant_types()
        alive[new_type] = int(alive.get(new_type, 0)) + 1
        var active := SynergyData.evaluate(alive)
        for s in active:
                var sid := str(s["id"])
                if not _active_synergy_ids.has(sid):
                        _active_synergy_ids[sid] = true
                        synergy_activated.emit(s)
        for m in active_mutants:
                if not is_instance_valid(m) or not m.has_method("apply_synergy_buff_live"):
                        continue
                var m_type := str(m.get_meta("syn_type", m.get("mutant_type") if "mutant_type" in m else ""))
                if m_type.is_empty():
                        continue
                var applied: Array = m.get_meta("syn_applied", []) as Array
                var hp := 1.0
                var dmg := 1.0
                var spd := 1.0
                var changed := false
                for s in active:
                        var sid := str(s["id"])
                        if applied.has(sid):
                                continue
                        # Баф только если синергия нацеливается на этот тип (family/members/all)
                        var b: Dictionary = SynergyData.buffs_for(m_type, [s])
                        if is_equal_approx(float(b["hp"]), 1.0) and is_equal_approx(float(b["dmg"]), 1.0) and is_equal_approx(float(b["speed"]), 1.0):
                                continue
                        applied.append(sid)
                        changed = true
                        hp *= float(b["hp"])
                        dmg *= float(b["dmg"])
                        spd *= float(b["speed"])
                if changed:
                        m.set_meta("syn_applied", applied)
                        m.apply_synergy_buff_live(hp, dmg, spd)


var _active_synergy_ids: Dictionary = {}


func remove_mutant(mutant: Node):
        if mutant in active_mutants:
                active_mutants.erase(mutant)
        if is_instance_valid(mutant):
                mutant.queue_free()


func get_mutant_cost(mutant_type: String) -> float:
        var base_cost = mutant_costs.get(mutant_type, 20.0)
        return base_cost * cost_multiplier


# ==================== ГЕТТЕРЫ ====================

func get_active_stalkers() -> Array[Node]:
        return active_stalkers.filter(func(s): return is_instance_valid(s))


func get_active_mutants() -> Array[Node]:
        return active_mutants.filter(func(m): return is_instance_valid(m))


func get_stalker_count() -> int:
        return active_stalkers.size()


func get_mutant_count() -> int:
        return active_mutants.size()


func get_stalkers_killed() -> int:
        return _stalkers_killed


func get_artifacts_stolen() -> int:
        return _artifacts_stolen


func get_total_mutants_spawned() -> int:
        return _mutants_spawned


# ==================== СТАТИСТИКА ====================

func record_artifact_stolen():
        _artifacts_stolen += 1


func reset_statistics():
        _stalkers_killed = 0
        _artifacts_stolen = 0
        _mutants_spawned = 0
        # print("Статистика спавна сброшена")


# ==================== НАСТРОЙКИ ====================

func set_health_multiplier(value: float):
        health_multiplier = value
        # print("Множитель здоровья мутантов: " + str(value))


func set_damage_multiplier(value: float):
        damage_multiplier = value
        # print("Множитель урона мутантов: " + str(value))


func set_cost_multiplier(value: float):
        cost_multiplier = value
        # print("Множитель стоимости мутантов: " + str(value))


## Звёздность из коллекции (тип -> звёзды): применяется к спавнящимся мутантам
func set_mutant_stars(stars: Dictionary):
        mutant_stars = stars.duplicate()
        if not mutant_stars.is_empty():
                var starred := []
                for type in mutant_stars:
                        if int(mutant_stars[type]) > 1:
                                starred.append("%s:%d★" % [type, int(mutant_stars[type])])
                if not starred.is_empty():
                        pass
                        # print("Звёздность мутантов: " + ", ".join(starred))


# ==================== ПАРАМЕТРЫ КАМПАНИИ ====================

## Весовой состав рангов из кампании: mix = [новички, ветераны, мастера] в процентах
func set_rank_weights(mix: Array):
        if mix.size() < 3:
                # print("set_rank_weights: ожидается массив из 3 процентов, получено: " + str(mix))
                return
        rank_weights = {
                "novice": float(mix[0]),
                "veteran": float(mix[1]),
                "master": float(mix[2])
        }
        # print("Состав рангов: н/в/м = %d/%d/%d%%" % [int(mix[0]), int(mix[1]), int(mix[2])])


## Доля элиты в волнах (Стражи башни 25/50/75/100): 0.25 = четверть отряда
func set_elite_share(pct: float):
        elite_share = clampf(pct, 0.0, 1.0)


## Множители статов врагов для текущего уровня кампании
func set_campaign_scaling(hp_mult: float, damage_mult: float, speed_mult: float):
        campaign_hp_mult = hp_mult
        campaign_damage_mult = damage_mult
        campaign_speed_mult = speed_mult
        # print("Масштаб кампании: HP x%.2f, урон x%.2f, скорость x%.2f" % [hp_mult, damage_mult, speed_mult])
