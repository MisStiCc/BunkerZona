# core/game_manager.gd
extends Node
## Глобальный менеджер игры (автозагрузка)

signal game_loaded(save_data)
signal game_saved(slot)
signal scene_changed(scene_name)

# Текущее состояние
var current_save_data = null
var is_in_lab: bool = true
var is_loading: bool = false
var current_scene_name: String = ""

# Уровень кампании, выбранный в лаборатории для следующего забега.
# 0 = идти на текущий рубеж (campaign_level сейва)
var selected_campaign_level: int = 0

# Режим следующего забега: "campaign", "tower" или "survival" (выбор в
# лаборатории, запоминается в настройках клиента)
var selected_run_mode: String = "campaign"

# Этаж Башни Монолита, выбранный в лаборатории (1..TowerData.TOTAL_FLOORS).
# Открытый рубеж хранится в сейве (tower_floor), выбранный этаж - в настройках.
var selected_tower_floor: int = 1

# Константы
const SAVE_DIR = "user://saves/"
const SAVE_FILE_PREFIX = "save_"
const SAVE_FILE_EXT = ".tres"
# Настройки клиента (вне сейвов): активный слот сохранения
const SETTINGS_PATH = "user://settings.cfg"
const AUTOSAVE_SLOT = 0
const MANUAL_SLOTS = 3

# Активный слот: 0 - автосейв, 1..3 - ручные слоты. Выбирается в настройках,
# привязывается при загрузке слота через главное меню
var active_save_slot: int = 0
## Предпочтение дальности видимости (неон-ручка 11.11): 0=ВЫКЛ (тумана
## нет), 1=СРЕДНЯЯ (0.6x), 2=МАКС (дизайн). Меняет FogManager при спавне зоны.
var fog_pref: int = 2


func _ready():
        add_to_group("game_manager")
        pass # print("GameManager: инициализирован")
        _migrate_legacy_user_data()
        _create_save_directory()
        _load_settings()
        _load_boot_save()
        Signals.game_started.emit()


## v0.31.1 «Бункер: Зона»: переименование проекта сменило user://-папку на ПК
## (%APPDATA%/Godot/app_userdata/<имя проекта>). Одноразово подтягиваем сейвы,
## настройки и аватар из старой папки StalkerRevert, чтобы прогресс не пропал.
func _migrate_legacy_user_data() -> void:
        var new_dir := ProjectSettings.globalize_path("user://")
        var parent := new_dir.trim_suffix("/")
        var legacy_dir := parent.get_base_dir().path_join("StalkerRevert")
        if not DirAccess.dir_exists_absolute(legacy_dir):
                return
        if FileAccess.file_exists(SAVE_DIR + SAVE_FILE_PREFIX + str(AUTOSAVE_SLOT) + SAVE_FILE_EXT):
                return # в новой папке уже есть свои сейвы — ничего не трогаем
        var legacy := DirAccess.open(legacy_dir)
        if legacy == null:
                return
        _copy_dir_recursive(legacy, legacy_dir, new_dir)
        print("GameManager: миграция данных из ", legacy_dir)


func _copy_dir_recursive(dir: DirAccess, src_base: String, dst_base: String) -> void:
        dir.list_dir_begin()
        var name := dir.get_next()
        while name != "":
                if name == "." or name == ".." or name == ".gdignore":
                        name = dir.get_next()
                        continue
                var src := src_base.path_join(name)
                var dst := dst_base.path_join(name)
                if dir.current_is_dir():
                        DirAccess.make_dir_recursive_absolute(dst)
                        var sub := DirAccess.open(src)
                        if sub:
                                _copy_dir_recursive(sub, src, dst)
                else:
                        if dir.copy(src, dst) != OK:
                                push_warning("Миграция: не скопирован " + src)
                name = dir.get_next()
        dir.list_dir_end()


func grant_mutant_reward(mutant_type: String, _rarity: String) -> String:
        """Награда гачи: новый мутант в коллекцию, дубль - КОПИЯ на ферму.
        Копию можно скормить на звезду этого же типа или как корм другому."""
        if not current_save_data or not current_save_data.lab_data:
                return ""
        var lab = current_save_data.lab_data
        if lab.unlocked_mutants.has(mutant_type):
                var copies: int = lab.add_farm_copy(mutant_type)
                save_game(0)
                return "ДУБЛЬ: копия на ферме (всего %d)" % copies
        lab.unlocked_mutants.append(mutant_type)
        save_game(0)
        return "НОВЫЙ МУТАНТ В КОЛЛЕКЦИИ"


func grant_artifact_reward(artifact_type: String):
        """Награда гачи: артефакт в коллекцию Зоны. Дубль даёт +1 звезду"""
        if not current_save_data or not current_save_data.lab_data:
                return
        var lab = current_save_data.lab_data
        if lab.won_artifacts.has(artifact_type):
                lab.add_artifact_star(artifact_type)
        else:
                lab.won_artifacts.append(artifact_type)
        save_game(0)


func upgrade_mutant_star(mutant_type: String) -> bool:
        """Лаборатория: поднять звезду мутанта за биомассу (500 * 2^(звёзды-1))"""
        var lab = get_lab_data()
        if not lab.unlocked_mutants.has(mutant_type):
                pass # print("Звёзды: мутант не в коллекции: " + mutant_type)
                return false
        var stars: int = lab.get_mutant_stars(mutant_type)
        if stars >= LabData.MAX_STARS:
                pass # print("Звёзды: у " + mutant_type + " уже максимальные звёзды")
                return false
        var cost: float = lab.get_star_upgrade_cost(stars)
        if lab.biomass < cost:
                pass # print("Звёзды: недостаточно биомассы (нужно %.0f, есть %.0f)" % [cost, lab.biomass])
                return false
        lab.biomass -= cost
        lab.add_mutant_star(mutant_type)
        pass # print("Звёзды: %s теперь %d/%d★ (за %.0f биомассы)" % [mutant_type, stars + 1, LabData.MAX_STARS, cost])
        save_to_active_slot()
        return true


func upgrade_artifact_star(artifact_type: String) -> bool:
        var lab = get_lab_data()
        if not lab.won_artifacts.has(artifact_type):
                pass # print("Звёзды: артефакт не в коллекции: " + artifact_type)
                return false
        var stars: int = lab.get_artifact_stars(artifact_type)
        if stars >= LabData.MAX_STARS:
                pass # print("Звёзды: у " + artifact_type + " уже максимальные звёзды")
                return false
        var cost: float = lab.get_star_upgrade_cost(stars)
        if lab.biomass < cost:
                pass # print("Звёзды: недостаточно биомассы (нужно %.0f, есть %.0f)" % [cost, lab.biomass])
                return false
        lab.biomass -= cost
        lab.add_artifact_star(artifact_type)
        pass # print("Звёзды: %s теперь %d/%d★ (за %.0f биомассы)" % [artifact_type, stars + 1, LabData.MAX_STARS, cost])
        save_to_active_slot()
        return true


# ==================== ФЕРМА: КОПИИ И КОРМ ====================

## Рецепт новой звезды N: N копий цели + 1 звёздный корм (копия мутанта
## той же звёздности, что и цель) + простые корма (2/4/6/8 копий 1★)
func get_star_requirements(mutant_type: String) -> Dictionary:
        var lab = get_lab_data()
        var stars: int = lab.get_mutant_stars(mutant_type)
        var copies_need: int = stars + 1
        var star_feed_need := 1
        var simple_need: int = GachaData.get_star_feed_cost(stars)
        var copies_have: int = lab.get_farm_copies(mutant_type)
        # Задача 44 (владелец): в слот копий идёт ЛЮБОЙ мутант той же звёздности,
        # не только целевой (для эксклюзивов Чёрного ящика 4 своих копий - нереально)
        var tier_copies: int = copies_have
        for t in lab.unlocked_mutants:
                if str(t) != mutant_type and lab.get_mutant_stars(str(t)) == stars:
                        tier_copies += lab.get_farm_copies(str(t))
        var star_have: int = lab.get_star_feed(mutant_type)
        var simple_have: int = lab.get_star_progress(mutant_type)
        var has_enough := tier_copies >= copies_need and star_have >= star_feed_need and simple_have >= simple_need
        return {
                "stars": stars,
                "max": stars >= LabData.MAX_STARS,
                "copies_have": copies_have, "copies_need": copies_need,
                "tier_copies_have": tier_copies,
                "star_have": star_have, "star_need": star_feed_need,
                "simple_have": simple_have, "simple_need": simple_need,
                "ready": has_enough,
        }


## Повысить звезду по полному рецепту (кнопка на ферме)
## Утилизация копий с фермы: очки по редкости (1/2/3/5),
## каждые 10 очков = 1 крутка артефактов, остаток копится в lab.recycle_points
# Очков утилизации за 1 крутку артефактов (спека D7: 10 делало фичу мёртвой)
const RECYCLE_ROLL_COST: int = 6

func recycle_copies(batch: Dictionary) -> Dictionary:
        var lab = get_lab_data()
        var points: int = lab.recycle_points
        var consumed := 0
        for t in batch:
                var type := str(t)
                var have: int = lab.get_farm_copies(type)
                var cnt: int = mini(int(batch[t]), have)
                for i in range(cnt):
                        lab.consume_farm_copy(type)
                        points += GachaData.get_fodder_value(type, true)
                        consumed += 1
        var rolls: int = points / RECYCLE_ROLL_COST
        lab.recycle_points = points % RECYCLE_ROLL_COST
        if rolls > 0:
                grant_anomaly_rolls(rolls, "утилизация копий")
        else:
                save_to_active_slot()
        pass # print("Утилизация: %d копий = %d очков -> %d круток (остаток %d)" % [consumed, points, rolls, lab.recycle_points])
        return {"rolls": rolls, "consumed": consumed, "points": points, "leftover": lab.recycle_points}


## Применить собранный в диалоге рецепт разом: копии цели + звёздный корм +
## словарь простых кормов {тип: количество}. Всё проверяется и списывается здесь.
func apply_star_recipe(target: String, copies: int, star_feed: String, simple: Dictionary, tier_extra: Dictionary = {}) -> String:
        var lab = get_lab_data()
        var req: Dictionary = get_star_requirements(target)
        if bool(req.get("max")):
                return "Звёзды уже максимальны"
        var copies_need: int = int(req.get("copies_need"))
        # Слот копий: свои копии цели + ЛЮБЫЕ той же звёздности (задача 44)
        var tier_sum: int = copies
        for t in tier_extra:
                tier_sum += int(tier_extra[t])
        if tier_sum < copies_need:
                return "Нужно копий той же ★: %d/%d" % [tier_sum, copies_need]
        if lab.get_star_feed(target) < 1 and star_feed.is_empty():
                return "Нужен звёздный корм - копия мутанта с %d★" % int(req.get("stars"))
        if lab.get_star_feed(target) < 1 and not star_feed.is_empty() and lab.get_mutant_stars(star_feed) != int(req.get("stars")):
                return "Звёздный корм должен быть с %d★ (у %s %d★)" % [int(req.get("stars")), GachaData.display_name(star_feed), lab.get_mutant_stars(star_feed)]
        var simple_need: int = int(req.get("simple_need"))
        if lab.get_star_progress(target) < simple_need:
                var total: int = lab.get_star_progress(target)
                for t in simple:
                        total += int(simple[t])
                if total < simple_need:
                        return "Нужно простых кормов: %d/%d" % [total, simple_need]
        # Бюджет потребления по типам: план <= запасы фермы (копийный слот
        # + звёздный корм + простые - всё из одних копий фермы)
        var planned: Dictionary = {}
        planned[target] = copies
        for t in tier_extra:
                planned[str(t)] = int(planned.get(str(t), 0)) + int(tier_extra[t])
        if not star_feed.is_empty() and lab.get_star_feed(target) < 1:
                planned[star_feed] = int(planned.get(star_feed, 0)) + 1
        for t in simple:
                planned[str(t)] = int(planned.get(str(t), 0)) + int(simple[t])
        for t in planned:
                if int(planned[t]) > lab.get_farm_copies(str(t)):
                        return "Не хватает копий %s: нужно %d, на ферме %d" % [GachaData.display_name(str(t)), int(planned[t]), lab.get_farm_copies(str(t))]
        
        # Списываем: ЧУЖИЕ той же ★ первыми (самые слабые - в корм), затем свои цели
        var extras: Array[String] = []
        for t in tier_extra:
                if int(tier_extra[t]) > 0 and str(t) != target:
                        extras.append(str(t))
        extras.sort_custom(func(a, b):
                var fa: int = GachaData.get_fodder_value(a, true)
                var fb: int = GachaData.get_fodder_value(b, true)
                if fa != fb:
                        return fa < fb
                return a < b)
        for t in extras:
                for i in range(int(tier_extra[t])):
                        lab.consume_farm_copy(t)
        for i in range(copies):
                lab.consume_farm_copy(target)
        # Звёздный корм (если ещё не заполнен быстрым кормлением)
        if lab.get_star_feed(target) < 1 and not star_feed.is_empty():
                lab.consume_farm_copy(star_feed)
                lab.add_star_feed(target)
        # Простые корма с клампом до потребности
        for t in simple:
                var remaining: int = simple_need - lab.get_star_progress(target)
                if remaining <= 0:
                        break
                var cnt: int = mini(int(simple[t]), lab.get_farm_copies(str(t)))
                cnt = mini(cnt, remaining)
                for i in range(cnt):
                        lab.consume_farm_copy(str(t))
                        lab.add_star_progress(target, 1)
        
        lab.clear_star_progress(target)
        lab.star_feed_progress.erase(target)
        lab.add_mutant_star(target)
        var new_stars: int = lab.get_mutant_stars(target)
        pass # print("Ферма: рецепт применён - %s -> %d/%d★" % [target, new_stars, LabData.MAX_STARS])
        save_to_active_slot()
        return "ЗВЕЗДА! %s теперь %d/%d★" % [GachaData.display_name(target), new_stars, LabData.MAX_STARS]


func try_upgrade_star(mutant_type: String) -> String:
        var lab = get_lab_data()
        var req: Dictionary = get_star_requirements(mutant_type)
        if bool(req.get("max")):
                return "Звёзды уже максимальны"
        if int(req.get("tier_copies_have")) < int(req.get("copies_need")):
                return "Нужно копий той же ★: %d/%d" % [int(req.get("tier_copies_have")), int(req.get("copies_need"))]
        if int(req.get("star_have")) < int(req.get("star_need")):
                return "Нужен звёздный корм: копия мутанта с %d★" % int(req.get("stars"))
        if int(req.get("simple_have")) < int(req.get("simple_need")):
                return "Нужно простых кормов: %d/%d" % [int(req.get("simple_have")), int(req.get("simple_need"))]
        # Копийный слот: чужие той же ★ слабейшие первыми, затем свои
        var left: int = int(req.get("copies_need"))
        var pool: Array[String] = []
        for t in lab.unlocked_mutants:
                if str(t) != mutant_type and lab.get_mutant_stars(str(t)) == int(req.get("stars")) and lab.get_farm_copies(str(t)) > 0:
                        pool.append(str(t))
        pool.sort_custom(func(a, b):
                var fa: int = GachaData.get_fodder_value(a, true)
                var fb: int = GachaData.get_fodder_value(b, true)
                if fa != fb:
                        return fa < fb
                return a < b)
        for t in pool:
                while left > 0 and lab.get_farm_copies(t) > 0:
                        lab.consume_farm_copy(t)
                        left -= 1
        for i in range(left):
                lab.consume_farm_copy(mutant_type)
        lab.clear_star_progress(mutant_type)
        lab.star_feed_progress.erase(mutant_type)
        lab.add_mutant_star(mutant_type)
        var new_stars: int = lab.get_mutant_stars(mutant_type)
        pass # print("Ферма: %s -> %d/%d★ (копий списано %d)" % [mutant_type, new_stars, LabData.MAX_STARS, int(req.get("copies_need"))])
        save_to_active_slot()
        return "ЗВЕЗДА! %s теперь %d/%d★" % [GachaData.display_name(mutant_type), new_stars, LabData.MAX_STARS]


## Задача 44 (владелец): ПОВЫСИТЬ РАЗОМ с ЦЕПОЧКОЙ. Если готового звёздного
## корма N★ нет - слабейший (N-1)★ доращается до корма (рекурсивно), простые
## копии идут слабейшие. Возвращает сообщение (ЗВЕЗДА!/ошибку)
func auto_boost(target: String, depth: int = 4) -> String:
        var lab = get_lab_data()
        var req: Dictionary = get_star_requirements(target)
        if bool(req.get("max")):
                return "Звёзды уже максимальны"
        var stars: int = int(req.get("stars"))
        var copies_need: int = int(req.get("copies_need"))
        # --- звёздный корм (с цепочкой доращивания) ---
        var feed := ""
        if int(req.get("star_have")) >= 1:
                pass   # бак уже полон
        else:
                feed = _free_same_star(target)
                if feed.is_empty() and depth > 0:
                        var lower: Array[String] = []
                        for t in lab.unlocked_mutants:
                                if str(t) != target and lab.get_mutant_stars(str(t)) == stars - 1 and lab.get_farm_copies(str(t)) > 0:
                                        lower.append(str(t))
                        lower.sort_custom(func(a, b):
                                var fa: int = GachaData.get_fodder_value(a, true)
                                var fb: int = GachaData.get_fodder_value(b, true)
                                if fa != fb:
                                        return fa < fb
                                return a < b)
                        for t in lower:
                                var err := auto_boost(str(t), depth - 1)
                                if err.begins_with("ЗВЕЗДА"):
                                        feed = str(t)
                                        break
                        if feed.is_empty() and lab.get_farm_copies(target) >= copies_need + 1:
                                feed = target   # свой резерв в звёздный бак (пул тонкий, свои есть)
                        if feed.is_empty():
                                return "Не из чего сделать звёздный корм %d★" % stars
                elif feed.is_empty() and lab.get_farm_copies(target) >= copies_need + 1:
                        feed = target   # свой резерв в звёздный бак
                if feed.is_empty():
                        return "Нет звёздного корма %d★" % stars
        # --- копийный слот: чужие той же ★ слабейшие, свои копии цели - резерв ---
        var tier: Dictionary = {}
        var left: int = copies_need
        var pool: Array[String] = []
        for t in lab.unlocked_mutants:
                if str(t) != target and lab.get_mutant_stars(str(t)) == stars and lab.get_farm_copies(str(t)) > 0:
                        pool.append(str(t))
        pool.sort_custom(func(a, b):
                var fa: int = GachaData.get_fodder_value(a, true)
                var fb: int = GachaData.get_fodder_value(b, true)
                if fa != fb:
                        return fa < fb
                var ca: int = lab.get_farm_copies(a)
                var cb: int = lab.get_farm_copies(b)
                return ca > cb)
        for t in pool:
                if left <= 0:
                        break
                var reserve: int = 1 if str(t) == feed else 0
                var take: int = mini(lab.get_farm_copies(str(t)) - reserve, left)
                if take > 0:
                        tier[str(t)] = take
                        left -= take
        var own := 0
        if left > 0:
                var own_cap: int = lab.get_farm_copies(target) - (1 if feed == target else 0)
                own = mini(own_cap, left)
                left -= own
        if left > 0:
                return "Не хватает копий той же ★: ещё %d" % left
        # --- простой корм: 1★ слабейшие (не занятые планом), затем прочие ниже ★ ---
        var simple: Dictionary = {}
        var sleft: int = int(req.get("simple_need")) - int(req.get("simple_have"))
        var s1: Array[String] = []
        for t in lab.unlocked_mutants:
                if lab.get_farm_copies(str(t)) <= 0:
                        continue
                var reserved: int = int(tier.get(str(t), 0))
                if str(t) == feed:
                        reserved += 1
                var free_c: int = lab.get_farm_copies(str(t)) - reserved
                if free_c <= 0:
                        continue
                # Фикс 11.11: было `< stars` - у 1★ цели ниже 1★ никого нет,
                # и «ПОВЫСИТЬ РАЗОМ» не собирала простой корм вообще (уDialog
                # АВТО при этом работал - там 1★). Теперь простым кормом
                # годятся 1★ мутанты для любой цели, как в окне рецепта.
                if lab.get_mutant_stars(str(t)) == 1 or lab.get_mutant_stars(str(t)) < stars:
                        s1.append(str(t))
        s1.sort_custom(func(a, b):
                var fa: int = GachaData.get_fodder_value(a, true)
                var fb: int = GachaData.get_fodder_value(b, true)
                if fa != fb:
                        return fa < fb
                return a < b)
        for t in s1:
                if sleft <= 0:
                        break
                var reserved: int = int(tier.get(str(t), 0))
                if str(t) == feed:
                        reserved += 1
                var take: int = mini(lab.get_farm_copies(str(t)) - reserved, sleft)
                if take > 0:
                        simple[str(t)] = take
                        sleft -= take
        if sleft > 0:
                return "Не хватает простых кормов: ещё %d" % sleft
        return apply_star_recipe(target, own, feed, simple, tier)


## Свободная чужая копия той же звёздности (для звёздного корма), "" - нет
func _free_same_star(target: String) -> String:
        var lab = get_lab_data()
        var stars: int = lab.get_mutant_stars(target)
        var best := ""
        var best_val := 1 << 30
        for t in lab.unlocked_mutants:
                if str(t) == target or lab.get_mutant_stars(str(t)) != stars:
                        continue
                if lab.get_farm_copies(str(t)) <= 0:
                        continue
                var val: int = GachaData.get_fodder_value(str(t), true)
                if val < best_val:
                        best_val = val
                        best = str(t)
        return best


## Скан без мутаций: сойдётся ли АВТО-рецепт на клоне сейва
func can_auto_boost(target: String, depth: int = 4) -> bool:
        var lab = get_lab_data()
        if lab == null:
                return false
        var clone = lab.duplicate(true)
        current_save_data.lab_data = clone
        var err := auto_boost(target, depth)
        current_save_data.lab_data = lab
        return err.begins_with("ЗВЕЗДА")


## Начислить крутки гачи МУТАНТОВ
func grant_mutant_rolls(count: int, _source: String = ""):
        if count <= 0 or not current_save_data or not current_save_data.lab_data:
                return
        var lab = current_save_data.lab_data
        lab.gacha_rolls_mutants += count
        pass # print("Крутки гачи мутантов +", count, " (", source, "), всего ", lab.gacha_rolls_mutants)
        save_to_active_slot()


## Начислить крутки АНОМАЛИЙНОЙ гачи (артефакты открывают аномалии)
func grant_anomaly_rolls(count: int, _source: String = ""):
        if count <= 0 or not current_save_data or not current_save_data.lab_data:
                return
        var lab = current_save_data.lab_data
        lab.gacha_rolls_artifacts += count
        pass # print("Аномалийные крутки +", count, " (", source, "), всего ", lab.gacha_rolls_artifacts)
        save_to_active_slot()


## Эксклюзивный мутант из Чёрного ящика (трек наград): новый -> коллекция,
## повтор -> копия на ферму (звёздный корм). Возвращает {type, name, status}.
func grant_exclusive_mutant(type: String) -> Dictionary:
        var lab = get_lab_data()
        var ex := GachaData.get_exclusive(type)
        if ex.is_empty() or lab == null:
                return {}
        var status := "new"
        if lab.unlocked_mutants.has(type):
                lab.add_farm_copy(type)
                status = "dup"
        else:
                lab.unlocked_mutants.append(type)
        save_to_active_slot()
        return {"type": type, "name": str(ex["name"]), "status": status}


## Эксклюзивы коллекции: питомцы Чёрных ящиков. Каждый забег начинается
## со свободным отрядом эксклюзивов у монолита (см. zone_controller).
func get_owned_exclusives() -> Array:
        var out: Array = []
        var lab = get_lab_data()
        if lab == null:
                return out
        for ex in GachaData.EXCLUSIVE_MUTANTS:
                if lab.unlocked_mutants.has(str(ex["type"])):
                        out.append(str(ex["type"]))
        return out


## Эксклюзивная аномалия из Чёрного ящика: новый -> коллекция, повтор -> +400 биомассы.
func grant_exclusive_anomaly(type: String) -> Dictionary:
        var lab = get_lab_data()
        var ex := GachaData.get_exclusive_anomaly(type)
        if ex.is_empty() or lab == null:
                return {}
        var status := "new"
        if lab.exclusive_anomalies.has(type):
                status = "dup"
                lab.biomass += 400.0
        else:
                lab.exclusive_anomalies.append(type)
        save_to_active_slot()
        return {"type": type, "name": str(ex["name"]), "status": status}


## Тип эксклюзивной аномалии, заменяющей базовую в бою ("" - обычная версия)
func owned_anomaly_exclusive_for(base_type: String) -> String:
        var lab = get_lab_data()
        if lab == null:
                return ""
        for ex in GachaData.EXCLUSIVE_ANOMALIES:
                if str(ex["base"]) == base_type and lab.exclusive_anomalies.has(str(ex["type"])):
                        return str(ex["type"])
        return ""

## Эксклюзивный мутант Чёрного ящика, заменяющий базовый вид в бою (v0.21.0)
func owned_mutant_exclusive_for(base_type: String) -> String:
        var lab = get_lab_data()
        if lab == null:
                return ""
        var first_owned := ""
        for ex in GachaData.EXCLUSIVE_MUTANTS:
                if str(ex["base"]) != base_type or not lab.unlocked_mutants.has(str(ex["type"])):
                        continue
                var ex_type := str(ex["type"])
                # v0.30.0: вариант, выбранный в набор, главнее порядка таблицы —
                # так игрок сам решает, какой вариант базы ставить с кнопки HUD.
                if lab.loadout_mutants.has(ex_type):
                        return ex_type
                if first_owned.is_empty():
                        first_owned = ex_type
        return first_owned


## Автосбор полевого набора: пустые списки заполняются первыми 9 открытыми
## видами (порядок как в HUD). Вызывается из HUD при входе в бой.
func ensure_loadout(anomaly_order: Array, mutant_order: Array) -> void:
        var lab = get_lab_data()
        if lab == null:
                return
        # D16: слоты набора 9 -> 12 с conv_slots12 (за флагом)
        lab.loadout_limit = StoreData.slots_allowed(current_save_data.owned if current_save_data else {})
        if lab.loadout_anomalies.is_empty():
                for t in anomaly_order:
                        if lab.loadout_anomalies.size() >= lab.loadout_limit:
                                break
                        var art_key := GachaData.get_artifact_for_anomaly(str(t))
                        if art_key.is_empty() or is_artifact_unlocked(art_key):
                                lab.loadout_anomalies.append(str(t))
        # Эксклюзивы Чёрного ящика в наборе переводим на базовый вид: кнопка боя
        # у базы, усиленный вариант ставит Зона при спавне (v0.21.0)
        var normalized: Array[String] = []
        for t in lab.loadout_mutants:
                var ex_base: String = GachaData.exclusive_base_of(str(t))
                var base_type: String = ex_base if not ex_base.is_empty() else str(t)
                if not normalized.has(base_type):
                        normalized.append(base_type)
        lab.loadout_mutants = normalized
        if lab.loadout_mutants.is_empty():
                for t in mutant_order:
                        if lab.loadout_mutants.size() >= lab.loadout_limit:
                                break
                        if is_mutant_unlocked(str(t)) or not owned_mutant_exclusive_for(str(t)).is_empty():
                                lab.loadout_mutants.append(str(t))
        save_to_active_slot()


# ==================== ГАЧА: КРУТКИ ====================

## Батч-крутка гачи мутантов: новый -> коллекция, дубль -> копия на ферму.
## Возвращает список {type, rarity, status}, status: new/dup
func spin_mutant_gacha(times: int) -> Array:
        var results: Array = []
        if times <= 0 or not current_save_data or not current_save_data.lab_data:
                return results
        var lab = current_save_data.lab_data
        times = mini(times, int(lab.gacha_rolls_mutants))
        if times <= 0:
                pass # print("Гача: крутки мутантов закончились")
                return results
        var level := get_campaign_level()
        for i in range(times):
                var roll: Dictionary = GachaData.roll_mutant_gacha(level)
                # ==== Гарант Химеры (правило владельца 14.11): 50-я крутка ====
                lab.chimera_pity += 1
                if lab.chimera_pity >= GachaData.CHIMERA_PITY:
                        var odd_guarantee: bool = lab.chimera_guarantees % 2 == 0
                        # нечётный гарант (1-й, 3-й...) = 100% Химера; чётный =
                        # 50% Химера / 50% другая легенда (веса пула легендарок)
                        if odd_guarantee or randi() % 2 == 0:
                                roll = {"type": "chimera", "rarity": "legendary", "guaranteed": true}
                        else:
                                var legend_pool: Array = (GachaData.MUTANT_POOL["legendary"] as Array).duplicate(true)
                                for e in legend_pool:
                                        if e[0] == "chimera":
                                                legend_pool.erase(e)
                                                break
                                var lt: String = GachaData._pick_weighted(legend_pool)
                                roll = {"type": lt, "rarity": "legendary", "guaranteed": true, "alt_legend": true}
                        lab.chimera_pity = 0
                        lab.chimera_guarantees += 1
                elif roll["type"] == "chimera":
                        # Химера выпала обычной круткой - счётчик до гаранта обнуляется
                        lab.chimera_pity = 0
                if lab.unlocked_mutants.has(roll["type"]):
                        lab.add_farm_copy(roll["type"])
                        roll["status"] = "dup"
                else:
                        lab.unlocked_mutants.append(roll["type"])
                        roll["status"] = "new"
                results.append(roll)
                # Супер-бонус: каждая обычная крутка приближает супер-крутку
                lab.super_pull_progress += 1
                if lab.super_pull_progress >= GachaData.SUPER_PITY:
                        lab.super_pull_progress = 0
                        lab.super_pulls += 1
        lab.gacha_rolls_mutants -= times
        pass # print("Гача мутантов: %d круток (ур. %d), осталось %d" % [times, level, lab.gacha_rolls_mutants])
        save_to_active_slot()
        return results


## Батч-крутка гачи артефактов: новый -> коллекция, дубль -> +1 звезда.
## status: new/star/dup_max
func spin_artifact_gacha(times: int) -> Array:
        var results: Array = []
        if times <= 0 or not current_save_data or not current_save_data.lab_data:
                return results
        var lab = current_save_data.lab_data
        times = mini(times, int(lab.gacha_rolls_artifacts))
        if times <= 0:
                pass # print("Гача: крутки артефактов закончились")
                return results
        var level := get_campaign_level()
        for i in range(times):
                var roll: Dictionary = GachaData.roll_artifact_gacha(level)
                if lab.won_artifacts.has(roll["type"]):
                        if lab.add_artifact_star(roll["type"]):
                                roll["status"] = "star"
                        else:
                                roll["status"] = "dup_max"
                else:
                        lab.won_artifacts.append(roll["type"])
                        roll["status"] = "new"
                # Ресурсный бонус артефакта: биомасса сразу в лабораторию,
                # энергия - в копилку забега (учитывается в параметрах запуска)
                lab.biomass += float(roll.get("biomass", 0.0))
                results.append(roll)
                # Супер-бонус: каждая обычная крутка приближает супер-крутку
                lab.super_pull_progress += 1
                if lab.super_pull_progress >= GachaData.SUPER_PITY:
                        lab.super_pull_progress = 0
                        lab.super_pulls += 1
        lab.gacha_rolls_artifacts -= times
        pass # print("Гача артефактов: %d круток (ур. %d), осталось %d" % [times, level, lab.gacha_rolls_artifacts])
        save_to_active_slot()
        return results


## СУПЕР-ПРИЗЫВ: тратит супер-крутки, бьёт ТОЛЬКО по эксклюзивам Чёрных
## ящиков (3 мутанта + 3 аномалии). Гарантия нового - в roll_super_gacha.
## Дубль мутанта -> копия на ферму, дубль аномалии -> +400 биомассы.
func spin_super_gacha(times: int) -> Array:
        var results: Array = []
        if times <= 0 or not current_save_data or not current_save_data.lab_data:
                return results
        var lab = current_save_data.lab_data
        times = mini(times, int(lab.super_pulls))
        if times <= 0:
                return results
        for _i in range(times):
                var roll: Dictionary = GachaData.roll_super_gacha(lab.unlocked_mutants, lab.exclusive_anomalies)
                if str(roll["kind"]) == "mut":
                        if lab.unlocked_mutants.has(str(roll["type"])):
                                lab.add_farm_copy(str(roll["type"]))
                                roll["status"] = "dup"
                        else:
                                lab.unlocked_mutants.append(str(roll["type"]))
                                roll["status"] = "new"
                else:
                        if lab.exclusive_anomalies.has(str(roll["type"])):
                                roll["status"] = "dup"
                                lab.biomass += 400.0
                        else:
                                lab.exclusive_anomalies.append(str(roll["type"]))
                                roll["status"] = "new"
                results.append(roll)
                # ПРИЗ НА ВЫБОР: каждая супер-крутка приближает бесплатный выбор приза
                lab.super_choice_progress += 1
                if lab.super_choice_progress >= GachaData.SUPER_CHOICE_PITY:
                        lab.super_choice_progress = 0
                        lab.super_choice_tokens += 1
        lab.super_pulls -= times
        save_to_active_slot()
        return results


## ПРИЗ НА ВЫБОР: за каждые 20 супер-призывов игрок сам называет эксклюзив
## Чёрного ящика (kind: mut|art). Выбор без рандома: дубль мутанта -> копия
## на ферму, дубль аномалии -> +400 биомассы (как в супер-призыве).
## ПРИЗ НА ВЫБОР: за каждые 20 супер-призывов игрок сам называет эксклюзив
## Чёрного ящика (kind: mut|art). Выбор без рандома: дубль мутанта -> копия
## на ферму, дубль аномалии -> +400 биомассы (как в супер-призыве).
func claim_super_choice(kind: String, type: String) -> Dictionary:
        if not current_save_data or not current_save_data.lab_data:
                return {}
        var lab = current_save_data.lab_data
        if int(lab.super_choice_tokens) <= 0:
                return {}
        if kind == "mut" and GachaData.get_exclusive(type).is_empty():
                return {}
        if kind != "mut" and GachaData.get_exclusive_anomaly(type).is_empty():
                return {}
        lab.super_choice_tokens -= 1
        var roll: Dictionary = {"kind": kind, "type": type, "rarity": "legendary", "status": "new"}
        if kind == "mut":
                if lab.unlocked_mutants.has(type):
                        lab.add_farm_copy(type)
                        roll["status"] = "dup"
                else:
                        lab.unlocked_mutants.append(type)
        else:
                if lab.exclusive_anomalies.has(type):
                        roll["status"] = "dup"
                        lab.biomass += 400.0
                else:
                        lab.exclusive_anomalies.append(type)
        save_to_active_slot()
        return roll

## Скормить копию ДРУГОГО типа как корм: очки по редкости корма.
## Корм должен быть с тем же числом звёзд, что у цели (звёздная пирамида)
func feed_fodder(fodder_type: String, target_type: String) -> String:
        var lab = get_lab_data()
        if lab.get_farm_copies(fodder_type) <= 0:
                return "Нет копий корма на ферме"
        var stars: int = lab.get_mutant_stars(target_type)
        if stars >= LabData.MAX_STARS:
                return "У цели уже максимальные звёзды"
        var fodder_stars: int = lab.get_mutant_stars(fodder_type)
        lab.consume_farm_copy(fodder_type)
        # Маршрут по бакам: корм той же звёздности -> звёздный (нужен 1),
        # всё остальное -> простой (2/4/6/8 копий)
        if fodder_stars == stars and lab.get_star_feed(target_type) < 1:
                var fed: int = lab.add_star_feed(target_type)
                pass # print("Ферма: %s (%d★) -> звёздный корм для %s (%d/1)" % [fodder_type, fodder_stars, target_type, fed])
                save_to_active_slot()
                return "Звёздный корм принят (%d/1)" % fed
        var progress: int = lab.add_star_progress(target_type, 1)
        var need: int = GachaData.get_star_feed_cost(stars)
        pass # print("Ферма: копия %s (%d★) -> простой корм для %s (%d/%d)" % [fodder_type, fodder_stars, target_type, progress, need])
        save_to_active_slot()
        if progress >= need:
                return "Простых кормов достаточно (%d/%d)" % [progress, need]
        return "Простой корм принят: %d/%d" % [progress, need]


## ===== МАГАЗИН СЕЗОНА (v0.19.0 «БАЗАР») =====
## Покупка за очки сезона (СП): эксклюзивы Чёрных ящиков, крутки, биомасса, копии.
func season_spend(points: int) -> bool:
        var lab = get_lab_data()
        if lab == null or lab.season_points < points:
                return false
        lab.season_points -= points
        save_to_active_slot()
        return true


func _season_price(kind: String, type: String = "") -> int:
        for e in GachaData.SEASON_SHOP:
                if str(e[0]) == kind and (type == "" or str(e[1]) == type):
                        return int(e[3])
        return 0


func buy_season_exclusive(kind: String, type: String) -> Dictionary:
        """Эксклюзив за СП: новый -> коллекция, дубликат -> копия/+400 био (как ЧЯ)"""
        var price := _season_price(kind, type)
        if price <= 0 or get_lab_data() == null:
                return {}
        if not season_spend(price):
                return {}
        var res: Dictionary = {}
        if kind == "ex_mut":
                res = grant_exclusive_mutant(type)
        else:
                res = grant_exclusive_anomaly(type)
        if res.is_empty():
                # выдача не сработала - возвращаем СП
                var lab = get_lab_data()
                if lab:
                        lab.season_points += price
        return res


func buy_season_rolls(gacha: String, times: int) -> bool:
        """Крутки x10 за СП (mutants/artifacts)"""
        var price := _season_price("rolls_mut" if gacha == "mutants" else "rolls_art")
        if price <= 0 or times != 10 or not season_spend(price):
                return false
        if gacha == "mutants":
                grant_mutant_rolls(times, "season_shop")
        else:
                grant_anomaly_rolls(times, "season_shop")
        return true


func buy_season_biomass() -> bool:
        """100 000 биомассы за СП"""
        var price := _season_price("biomass")
        if price <= 0 or not season_spend(price):
                return false
        var lab = get_lab_data()
        if lab == null:
                return false
        lab.biomass += 100000.0
        save_to_active_slot()
        return true


func buy_season_copy(mutant_type: String) -> bool:
        """Копия мутанта на ферму за СП (корм звёзд / обменник)"""
        var price := _season_price("copy", mutant_type)
        if price <= 0 or not season_spend(price):
                return false
        var lab = get_lab_data()
        if lab == null:
                return false
        lab.add_farm_copy(mutant_type)
        save_to_active_slot()
        return true


func buy_season_mutant(type: String) -> Dictionary:
        """Мутант гачи за СП (v0.22.0): новый -> коллекция, дубликат -> копия на ферму"""
        var price := _season_price("mut", type)
        if price <= 0 or get_lab_data() == null:
                return {}
        if not season_spend(price):
                return {}
        var lab = get_lab_data()
        var status := "new"
        if lab.unlocked_mutants.has(type):
                lab.add_farm_copy(type)
                status = "dup"
        else:
                lab.unlocked_mutants.append(type)
        save_to_active_slot()
        return {"type": type, "name": GachaData.display_name(type), "status": status}


func buy_season_artifact(type: String) -> bool:
        """Артефакт за СП (v0.22.0): аномалия откроется, артефакт придёт в бой"""
        var price := _season_price("art", type)
        var lab = get_lab_data()
        if price <= 0 or lab == null:
                return false
        if not season_spend(price):
                return false
        lab.pending_artifacts.append(type)
        if not lab.won_artifacts.has(type):
                lab.won_artifacts.append(type)
        save_to_active_slot()
        return true


## ===== ОБМЕННИК (v0.19.0): артефакты выбросов и биомасса -> очки сезона =====
func exchange_all_artifacts_to_sp() -> Dictionary:
        var lab = get_lab_data()
        if lab == null:
                return {}
        var count: int = lab.artifacts_common.size() + lab.artifacts_rare.size() + lab.artifacts_legendary.size()
        if count <= 0:
                return {}
        var sp: int = lab.artifacts_common.size() * int(GachaData.EXCHANGE_ARTIFACT_SP.get("common", 1))
        sp += lab.artifacts_rare.size() * int(GachaData.EXCHANGE_ARTIFACT_SP.get("rare", 3))
        sp += lab.artifacts_legendary.size() * int(GachaData.EXCHANGE_ARTIFACT_SP.get("legendary", 10))
        lab.artifacts_common.clear()
        lab.artifacts_rare.clear()
        lab.artifacts_legendary.clear()
        lab.season_points += sp
        Prog.note_season_sp("exchange", sp)
        save_to_active_slot()
        return {"count": count, "sp": sp}


func exchange_all_farm_copies_to_sp() -> Dictionary:
        """Копии фермы -> СП (v0.22.0): 1 копия = 2 СП, излишки дубликатов и копий с событий"""
        var lab = get_lab_data()
        if lab == null:
                return {}
        var count := 0
        for t in lab.farm_copies:
                count += int(lab.farm_copies[t])
        if count <= 0:
                return {}
        var sp: int = count * int(GachaData.EXCHANGE_COPY_SP)
        lab.farm_copies.clear()
        lab.season_points += sp
        Prog.note_season_sp("exchange", sp)
        save_to_active_slot()
        return {"count": count, "sp": sp}


func exchange_biomass_to_sp() -> bool:
        var lab = get_lab_data()
        if lab == null or lab.biomass < float(GachaData.EXCHANGE_BIOMASS_STEP):
                return false
        lab.biomass -= float(GachaData.EXCHANGE_BIOMASS_STEP)
        lab.season_points += GachaData.EXCHANGE_BIOMASS_SP
        Prog.note_season_sp("exchange", GachaData.EXCHANGE_BIOMASS_SP)
        save_to_active_slot()
        return true


func buy_shop_mutant(mutant_type: String, price: float) -> bool:
        """Магазин: купить мутанта за биомассу лаборатории (придёт на забег)"""
        if not current_save_data or not current_save_data.lab_data:
                return false
        var lab = current_save_data.lab_data
        if not is_mutant_unlocked(mutant_type):
                pass # print("Магазин: мутант не разблокирован (кампания): " + mutant_type)
                return false
        if lab.biomass < price:
                pass # print("Магазин: недостаточно биомассы (нужно ", price, ")")
                return false
        lab.biomass -= price
        lab.pending_mutants.append(mutant_type)
        save_game(0)
        return true


func buy_shop_artifact(artifact_type: String, price: float) -> bool:
        if not current_save_data or not current_save_data.lab_data:
                return false
        var lab = current_save_data.lab_data
        if not is_artifact_unlocked(artifact_type):
                pass # print("Магазин: артефакт не разблокирован (кампания): " + artifact_type)
                return false
        if lab.biomass < price:
                pass # print("Магазин: недостаточно биомассы (нужно ", price, ")")
                return false
        lab.biomass -= price
        lab.pending_artifacts.append(artifact_type)
        # Купленный арт получен - соответствующая аномалия открывается
        if not lab.won_artifacts.has(artifact_type):
                lab.won_artifacts.append(artifact_type)
                pass # print("КОЛЛЕКЦИЯ: открыт артефакт из магазина - аномалия доступна: " + artifact_type)
        save_game(0)
        return true


func consume_shop_purchases() -> Dictionary:
        """Забег начинается: забираем купленное из лаборатории"""
        var result := {"mutants": [], "artifacts": []}
        if current_save_data and current_save_data.lab_data:
                var lab = current_save_data.lab_data
                result["mutants"] = lab.pending_mutants.duplicate()
                result["artifacts"] = lab.pending_artifacts.duplicate()
                lab.pending_mutants.clear()
                lab.pending_artifacts.clear()
                save_game(0)
        return result


func has_chimera_unlocked() -> bool:
        if current_save_data and current_save_data.lab_data:
                return current_save_data.lab_data.unlocked_mutants.has("chimera")
        return false


# ==================== ГЕЙТИНГ КОЛЛЕКЦИИ ====================

func is_mutant_unlocked(mutant_type: String) -> bool:
        return get_lab_data().unlocked_mutants.has(mutant_type)


func is_artifact_unlocked(artifact_type: String) -> bool:
        return get_lab_data().won_artifacts.has(artifact_type)


## Коллекция = слабейшие с самого начала + всё, что открыл уровень кампании.
## Вызывается при загрузке сейва, новой игре и после победы на уровне:
## старые сейвы и пропущенные награды подтягиваются автоматически.
func sync_collection_unlocks():
        if not current_save_data or not current_save_data.lab_data:
                return
        var lab = current_save_data.lab_data
        var changed := false
        for type in GachaData.get_default_unlocked_mutants():
                if not lab.unlocked_mutants.has(type):
                        lab.unlocked_mutants.append(type)
                        changed = true
        for type in GachaData.get_default_unlocked_artifacts():
                if not lab.won_artifacts.has(type):
                        lab.won_artifacts.append(type)
                        changed = true
        var level := get_campaign_level()
        for l in range(1, level + 1):
                if _grant_campaign_unlocks(lab, l):
                        changed = true
        if changed:
                pass # print("Коллекция синхронизирована с кампанией (уровень ", level, ")")


## Открыть всё, что положено на уровне кампании. True - если что-то открылось
func _grant_campaign_unlocks(lab, level: int) -> bool:
        var entry: Dictionary = GachaData.get_unlocks_at(level)
        var changed := false
        for type in entry.get("mutants", []):
                if not lab.unlocked_mutants.has(type):
                        lab.unlocked_mutants.append(type)
                        pass # print("КОЛЛЕКЦИЯ: открыт мутант ", type, " (уровень кампании ", level, ")")
                        changed = true
        for type in entry.get("artifacts", []):
                if not lab.won_artifacts.has(type):
                        lab.won_artifacts.append(type)
                        pass # print("КОЛЛЕКЦИЯ: открыт артефакт ", type, " (уровень кампании ", level, ")")
                        changed = true
        return changed


func _create_save_directory():
        var dir = DirAccess.open("user://")
        if not dir.dir_exists("saves"):
                dir.make_dir("saves")
        pass # print("Директория сохранений создана")


# ==================== НАСТРОЙКИ КЛИЕНТА ====================

func _load_settings():
        var cfg = ConfigFile.new()
        if cfg.load(SETTINGS_PATH) == OK:
                active_save_slot = clampi(int(cfg.get_value("game", "active_save_slot", AUTOSAVE_SLOT)), AUTOSAVE_SLOT, MANUAL_SLOTS)
                selected_run_mode = str(cfg.get_value("game", "run_mode", "campaign"))
                fog_pref = clampi(int(cfg.get_value("video", "fog_pref", 2)), 0, 2)
        pass # print("Активный слот сохранения: " + ("автосейв" if active_save_slot == AUTOSAVE_SLOT else str(active_save_slot)))


func _save_settings():
        var cfg = ConfigFile.new()
        cfg.set_value("game", "active_save_slot", active_save_slot)
        cfg.set_value("game", "run_mode", selected_run_mode)
        cfg.set_value("video", "fog_pref", fog_pref)
        var error = cfg.save(SETTINGS_PATH)
        if error != OK:
                pass # print("Не удалось сохранить настройки: код " + str(error))


## Режим забега: кампания, Башня Монолита или выживание
func get_selected_run_mode() -> String:
        if selected_run_mode == "survival" or selected_run_mode == "tower":
                return selected_run_mode
        return "campaign"


func set_selected_run_mode(mode: String) -> bool:
        if mode != "campaign" and mode != "survival" and mode != "tower":
                return false
        selected_run_mode = mode
        _save_settings()
        return true


## Рубеж Башни: самый высокий открытый этаж (из сейва)
func get_tower_frontier() -> int:
        if current_save_data:
                return clampi(int(current_save_data.tower_floor), 1, TowerData.TOTAL_FLOORS)
        return 1


## Выбранный этаж Башни (клампится к открытому рубежу)
func get_selected_tower_floor() -> int:
        return clampi(selected_tower_floor, 1, get_tower_frontier())


func set_selected_tower_floor(floor_num: int) -> bool:
        if floor_num < 1 or floor_num > get_tower_frontier():
                return false
        selected_tower_floor = floor_num
        return true


func get_active_save_slot() -> int:
        return active_save_slot


func set_active_save_slot(slot: int) -> bool:
        if slot < AUTOSAVE_SLOT or slot > MANUAL_SLOTS:
                return false
        active_save_slot = slot
        _save_settings()
        return true


## Сохранить прогресс в активный слот (автосейвы и UI-кнопки)
func save_to_active_slot() -> bool:
        return save_game(active_save_slot)


func _load_boot_save():
        # При старте подхватываем сохранение активного слота: автосейв или ручной
        var path = SAVE_DIR + SAVE_FILE_PREFIX + str(active_save_slot) + SAVE_FILE_EXT
        if FileAccess.file_exists(path):
                var save = _load_encrypted(path)
                if save and save is SaveData:
                        current_save_data = save
                        _migrate_campaign_progress(save)
                        sync_collection_unlocks()
                        pass # print("Сохранение активного слота загружено: " + str(active_save_slot))
                else:
                        pass # print("Файл сохранения активного слота поврежден: " + path)
        else:
                pass # print("Сохранение активного слота не найдено: " + path)


func change_scene(scene_name: String, params: Dictionary = {}):
        pass # print("Смена сцены на: " + scene_name)
        current_scene_name = scene_name
        scene_changed.emit(scene_name)
        
        match scene_name:
                "main_menu":
                        is_in_lab = true
                        _transition_to_scene("res://scenes/ui/main_menu.tscn")
                "lab":
                        is_in_lab = true
                        _transition_to_scene("res://scenes/lab/lab.tscn")
                "gacha":
                        # Гача Зоны - отдельный полноэкранный узел комплекса
                        is_in_lab = true
                        _transition_to_scene("res://scenes/ui/gacha.tscn")
                "profile":
                        # Профиль «Сканер личности» - отдельный полноэкранный терминал
                        is_in_lab = true
                        _transition_to_scene("res://scenes/ui/profile.tscn")
                "run":
                        is_in_lab = false
                        # Дверь бункера: уходя из комплекса - открывается
                        _play_door_sound(false)
                        _setup_run_params(params)
                        _transition_to_scene("res://scenes/main/main.tscn")
                _:
                        pass # print("Неизвестная сцена: " + scene_name)


## Дверь бункера (задание 27): open - старт забега (выход из комплекса),
## close - возврат в лабу. Нет ключа - тихо (SoundManager сам молчит).
func _play_door_sound(opening: bool):
        var sm = get_tree().get_first_node_in_group("sound_manager")
        if sm and sm.has_method("play_sound"):
                sm.play_sound("bunker_door_open" if opening else "bunker_door_close", 0.8)


func _transition_to_scene(scene_path: String):
        is_loading = true
        var error = get_tree().change_scene_to_file(scene_path)
        if error != OK:
                pass # print("Ошибка загрузки сцены: " + scene_path + " код: " + str(error))
                Signals.error_occurred.emit(error, "Ошибка загрузки сцены", "GameManager")
        is_loading = false


func _setup_run_params(params: Dictionary):
        var bonuses = {}
        if current_save_data and current_save_data.lab_data:
                bonuses = current_save_data.lab_data.get_bonuses()

        # Режим забега: кампания (уровень из лаборатории) или выживание
        var run_mode := get_selected_run_mode()
        # D19: ОХОТА запускается отдельной кнопкой (params.hunt), селектор не трогаем
        if bool(params.get("hunt", false)):
                run_mode = "hunt"
        params["run_mode"] = run_mode
        params["campaign_mode"] = get_campaign_mode()

        if run_mode == "tower":
                # Башня Монолита: параметры этажа совместимы с campaign_params
                # (ZoneController применяет их в кампанной ветке), при этом рубеж
                # кампании не двигается - гвард в _apply_campaign_result
                var tower_floor := get_selected_tower_floor()
                params["tower_floor"] = tower_floor
                params["campaign_level"] = tower_floor
                params["campaign_params"] = TowerData.get_floor_params(tower_floor)
        elif run_mode == "survival":
                # Выживание: параметры первой волны; следующие считает ZoneController
                # после каждой волны (эскалация - в SurvivalData)
                params["survival_params"] = SurvivalData.get_wave_params(1, get_campaign_mode())
        elif run_mode == "hunt":
                # D19 ОХОТА: боссы дня, таймер, без Монолита/волн/выбросов
                params["hunt_bosses"] = BossHuntData.get_today_bosses()
                params["hunt_time"] = BossHuntData.HUNT_TIME
                # D21 Гильд-босс: рейд по боссу недели, урон = вклад
                if bool(params.get("guild_boss", false)):
                        params["hunt_bosses"] = [GuildSys.boss_id()]
                        params["guild_boss"] = true
                        params["hunt_time"] = GuildData.RAID_TIME
        else:
                # Кампания: уровень выбран в лаборатории (или текущий рубеж)
                var campaign_level := get_selected_or_frontier_level()
                params["campaign_level"] = campaign_level
                # NG+ (D12): цикл кампании - множители врагов/награды
                var cycle := get_campaign_cycle()
                params["campaign_cycle"] = cycle
                params["campaign_params"] = CampaignData.get_level_params(campaign_level, get_campaign_mode(), cycle)
                # Переигрывание пройденного уровня: награда урезана, рубеж не двигается
                params["campaign_replay"] = campaign_level < get_campaign_level()

        # Стартовая биомасса в бою: остаток лаборатории + 300 базы.
        # Остаток СПИСЫВАЕТСЯ из лаборатории (перенос припасов на фронт)
        params["start_biomass"] = 300.0
        if run_mode == "hunt":
                params["start_biomass"] = BossHuntData.HUNT_BUDGET
        if current_save_data and current_save_data.lab_data:
                params["start_biomass"] += current_save_data.lab_data.biomass
                current_save_data.lab_data.biomass = 0.0
                
                if params.has("bonuses"):
                        for key in bonuses:
                                if params["bonuses"].has(key):
                                        params["bonuses"][key] *= bonuses[key]
                                else:
                                        params["bonuses"][key] = bonuses[key]
                else:
                        params["bonuses"] = bonuses
                
                params["bonuses"]["monolith_energy_bonus"] = current_save_data.lab_data.get_monolith_energy_bonus()
                params["bonuses"]["monolith_regen_mult"] = current_save_data.lab_data.get_monolith_regen_mult()
                params["bonuses"]["rare_chance_bonus"] = current_save_data.lab_data.get_rare_chance_bonus()
                # Звёздность коллекции: спавнящиеся мутанты получают свои звёзды
                params["mutant_stars"] = current_save_data.lab_data.mutant_stars.duplicate()
                # D18: шаги Прорыва едут в бой вместе со звёздами
                params["mutant_awakens"] = current_save_data.lab_data.awaken_stars.duplicate()
                params["artifact_stars"] = current_save_data.lab_data.artifact_stars.duplicate()
        
        get_tree().root.set_meta("run_params", params)
        pass # print("Параметры забега установлены: " + str(params))


## П1.5 security_audit (03.11.2026): сейвы шифруются (FileAccess с ключом),
## открытый .tres старых версий читается как раньше и при первом же
## сохранении переписывается шифрованным. Ключ = соль + OS.get_unique_id()
## (на десктопе unique_id пуст — ключ вырождается в соль: планка против
## редактирования блокнотом, полноценная защита — Этап 3, сервер).
func _save_cipher_key() -> String:
        return "bunker-zona-save-v1:" + OS.get_unique_id()


## Ресурс -> шифрованный файл. Промежуточный .tres нужен ResourceSaver'у
## (формат выбирается по расширению), после шифровки удаляется.
func _save_encrypted(res: Resource, path: String) -> bool:
        var tmp := path.get_basename() + "_cipher" + SAVE_FILE_EXT
        if ResourceSaver.save(res, tmp) != OK:
                return false
        var raw := FileAccess.get_file_as_bytes(tmp)
        DirAccess.remove_absolute(tmp)
        if raw.is_empty():
                return false
        var f := FileAccess.open_encrypted_with_pass(path, FileAccess.WRITE, _save_cipher_key())
        if f == null:
                return false
        f.store_buffer(raw)
        f.close()
        return true


## Шифрованный сейв -> ресурс; не наш формат (открытый .tres) — прямое
## чтение (миграция). Опознание расшифровки — префикс текстового ресурса.
func _load_encrypted(path: String) -> Resource:
        var f := FileAccess.open_encrypted_with_pass(path, FileAccess.READ, _save_cipher_key())
        if f != null:
                var raw := f.get_buffer(f.get_length())
                f.close()
                if raw.slice(0, 12) == "[gd_resource".to_ascii_buffer():
                        var tmp := path.get_basename() + "_cipher" + SAVE_FILE_EXT
                        var tf := FileAccess.open(tmp, FileAccess.WRITE)
                        if tf:
                                tf.store_buffer(raw)
                                tf.close()
                                var res := ResourceLoader.load(tmp, "Resource", ResourceLoader.CACHE_MODE_IGNORE)
                                DirAccess.remove_absolute(tmp)
                                if res != null:
                                        return res
        return load(path)


## Аварийный замок (инцидент 11.11: headless-тест с подменённым сейвом
## перезаписал слот владельца через ролловер сезона). Тесты ставят true.
var save_locked: bool = false


func save_game(slot: int) -> bool:
        if save_locked:
                return false
        if not current_save_data:
                current_save_data = SaveData.new()
                pass # print("Создан новый SaveData")
        
        current_save_data.save_time = Time.get_datetime_string_from_system()
        
        var path = SAVE_DIR + SAVE_FILE_PREFIX + str(slot) + SAVE_FILE_EXT
        var error = Error.OK if _save_encrypted(current_save_data, path) else Error.FAILED
        
        if error == OK:
                game_saved.emit(slot)
                Signals.game_saved.emit(slot, current_save_data.save_time)
                pass # print("Игра сохранена в слот " + str(slot))
                
                if slot != 0:
                        var autopath = SAVE_DIR + SAVE_FILE_PREFIX + "0" + SAVE_FILE_EXT
                        _save_encrypted(current_save_data, autopath)
                        pass # print("Автосохранение обновлено")
                
                return true
        else:
                pass # print("Ошибка сохранения в слот " + str(slot) + " код: " + str(error))
                Signals.error_occurred.emit(error, "Ошибка сохранения", "GameManager")
                return false


func load_game(slot: int) -> bool:
        var path = SAVE_DIR + SAVE_FILE_PREFIX + str(slot) + SAVE_FILE_EXT
        
        if not FileAccess.file_exists(path):
                pass # print("Сохранение не найдено: " + path)
                return false

        var save = _load_encrypted(path)
        if save and save is SaveData:
                current_save_data = save
                _migrate_campaign_progress(save)
                sync_collection_unlocks()
                # Загруженный слот становится активным: весь дальнейший прогресс пишется сюда
                active_save_slot = clampi(slot, AUTOSAVE_SLOT, MANUAL_SLOTS)
                _save_settings()
                game_loaded.emit(save)
                Signals.game_loaded.emit(slot, save)
                pass # print("Игра загружена из слота " + str(slot) + ", слот активирован")
                return true
        
        pass # print("Файл сохранения поврежден: " + path)
        return false


func delete_save(slot: int) -> bool:
        var path = SAVE_DIR + SAVE_FILE_PREFIX + str(slot) + SAVE_FILE_EXT
        
        if FileAccess.file_exists(path):
                var error = DirAccess.remove_absolute(path)
                if error == OK:
                        Signals.save_deleted.emit(slot)
                        pass # print("Сохранение удалено из слота " + str(slot))
                        return true
                else:
                        pass # print("Ошибка удаления сохранения: " + str(error))
                        return false
        
        return false


func get_save_info(slot: int) -> Dictionary:
        var path = SAVE_DIR + SAVE_FILE_PREFIX + str(slot) + SAVE_FILE_EXT
        
        if not FileAccess.file_exists(path):
                return {
                        "exists": false,
                        "slot": slot
                }

        var save = _load_encrypted(path)
        if save and save is SaveData:
                return {
                        "exists": true,
                        "slot": slot,
                        "save_time": save.save_time,
                        "run_number": save.lab_data.run_number if save.lab_data else 1,
                        "biomass": save.lab_data.biomass if save.lab_data else 0.0,
                        "wins": save.statistics.wins if save.statistics else 0,
                        "losses": save.statistics.losses if save.statistics else 0,
                        "total_runs": save.statistics.total_runs if save.statistics else 0,
                        "anomaly_upgrades": save.lab_data.get_total_anomaly_levels() if save.lab_data else 0,
                        "mutant_upgrades": save.lab_data.get_total_mutant_levels() if save.lab_data else 0,
                        "monolith_upgrades": save.lab_data.get_total_monolith_levels() if save.lab_data else 0
                }
        
        return {"exists": false, "slot": slot}


func get_all_saves_info() -> Array[Dictionary]:
        # Ручные слоты 1..3; автосейв (0) в список загрузки не входит -
        # он подхватывается сам при старте, если активен
        var info: Array[Dictionary] = []
        for i in range(1, MANUAL_SLOTS + 1):
                info.append(get_save_info(i))
        return info


func start_new_game():
        pass # print("Начало новой игры")
        current_save_data = SaveData.new()
        current_save_data.lab_data = LabData.new()
        current_save_data.statistics = GameStatistics.new()
        selected_campaign_level = 0
        sync_collection_unlocks()

        if save_to_active_slot():
                change_scene("lab")
        else:
                pass # print("Не удалось создать новую игру")


func get_lab_data():
        if not current_save_data:
                current_save_data = SaveData.new()
                current_save_data.lab_data = LabData.new()
                pass # print("Создан новый LabData")
        
        if not current_save_data.lab_data:
                current_save_data.lab_data = LabData.new()
                pass # print("LabData создан в существующем SaveData")
        
        return current_save_data.lab_data


func get_statistics():
        if not current_save_data:
                current_save_data = SaveData.new()
                current_save_data.statistics = GameStatistics.new()
                pass # print("Создан новый GameStatistics")
        
        if not current_save_data.statistics:
                current_save_data.statistics = GameStatistics.new()
                pass # print("GameStatistics создан в существующем SaveData")
        
        return current_save_data.statistics


# ==================== КАМПАНИЯ ====================

## Сейвы до введения кампании: рубеж восстановления - от числа забегов
func _migrate_campaign_progress(save: SaveData):
        if save.campaign_level <= 1 and save.lab_data and save.lab_data.run_number > 1:
                save.campaign_level = clampi(save.lab_data.run_number, 1, CampaignData.TOTAL_LEVELS)
                pass # print("Кампания восстановлена по числу забегов: уровень " + str(save.campaign_level))


func get_campaign_level() -> int:
        if current_save_data:
                return clampi(current_save_data.campaign_level, 1, CampaignData.TOTAL_LEVELS)
        return 1


func get_campaign_mode() -> String:
        if current_save_data and CampaignData.MODE_MULTIPLIERS.has(current_save_data.campaign_mode):
                return current_save_data.campaign_mode
        return CampaignData.MODE_NORMAL


func set_campaign_mode(mode: String):
        if current_save_data and CampaignData.MODE_MULTIPLIERS.has(mode):
                current_save_data.campaign_mode = mode
                save_to_active_slot()


## Уровень для следующего забега: выбранный в лаборатории или текущий рубеж
func get_selected_or_frontier_level() -> int:
        var frontier := get_campaign_level()
        if selected_campaign_level >= 1 and selected_campaign_level <= frontier:
                return selected_campaign_level
        return frontier


func is_campaign_completed() -> bool:
        return current_save_data != null and current_save_data.campaign_completed


## NG+ (D12): текущий цикл кампании (1 = базовая кампания)
func get_campaign_cycle() -> int:
        return current_save_data.campaign_cycle if current_save_data else 1


## D18 Прорыв (5★→6★): Искры Пробуждения + биомасса x цикл NG+
func apply_awaken(target: String) -> String:
        if current_save_data == null or current_save_data.lab_data == null:
                return "нет сейва"
        var lab = current_save_data.lab_data
        if lab.get_mutant_stars(target) < lab.MAX_STARS:
                return "нужны ровно 5 звёзд"
        if lab.get_awaken(target) >= 5:
                return "Прорыв уже на максимуме"
        var cycle: int = current_save_data.campaign_cycle if "campaign_cycle" in current_save_data else 1
        var bio_cost: float = lab.AWAKEN_COST_BIO * float(cycle)
        if lab.awaken_sparks < lab.AWAKEN_COST_SPARKS:
                return "Нужно Искр Пробуждения: %d" % lab.AWAKEN_COST_SPARKS
        if lab.biomass < bio_cost:
                return "Нужно биомассы: %d" % int(bio_cost)
        lab.awaken_sparks -= lab.AWAKEN_COST_SPARKS
        lab.biomass -= bio_cost
        lab.add_awaken(target)
        save_to_active_slot()
        Prog.bump_task("awaken", 1)
        return ""


## Победа в забеге: сдвигаем рубеж кампании, если пройден frontier-уровень
func _apply_campaign_result(result: Dictionary):
        # Башня: этажи Башни Монолита не двигают рубеж кампании
        if str(result.get("mode", "")) in ["tower", "hunt"]:
                return
        var success: bool = result.get("success", false)
        var level: int = result.get("campaign_level", 0)
        if not success or level <= 0:
                return

        # NG+ (D12): кампания пройдена - каждая победа на 100-м закрывает цикл
        # (ровно один инкремент на цикл: гвард campaign_cycle_100)
        if current_save_data.campaign_completed:
                if level >= CampaignData.TOTAL_LEVELS                                 and current_save_data.campaign_cycle_100 < current_save_data.campaign_cycle:
                                current_save_data.campaign_cycle_100 = current_save_data.campaign_cycle
                                current_save_data.campaign_cycle += 1
                                pass # print("NG+ : цикл закрыт, Зона мутирует - цикл " + str(current_save_data.campaign_cycle))
                return

        if level >= CampaignData.TOTAL_LEVELS:
                current_save_data.campaign_completed = true
                pass # print("КАМПАНИЯ ПРОЙДЕНА! Все 100 колец Зоны за спиной.")
                return

        if level >= current_save_data.campaign_level:
                current_save_data.campaign_level = mini(level + 1, CampaignData.TOTAL_LEVELS)
                pass # print("Кампания: открыт уровень " + str(current_save_data.campaign_level))
                _grant_campaign_unlocks(current_save_data.lab_data, current_save_data.campaign_level)


## Арена: какой тип забега стартован из арены ("challenge"/"defense"/"")
## Ставится lab_controller перед стартом выживания, гасится в process_run_result
var arena_run_kind: String = ""

## D23 Война гильдий: следующий забег выживания - оборона Бункера по войне.
## Ставится гильд-оверлеем («В БОЙ»), гасится в process_run_result;
## сезонный СП арены и её счётчики войной НЕ двигаются
var war_defense_run: bool = false

## Арена-вызов: волна соперника, которую надо превзойти (0 - вольный забег).
## Ставится lab_controller при принятии вызова; ZoneController читает при сборе
## результата (прошёл больше волн, чем у вызванного = ПОБЕДА); гасится в process_run_result
var arena_target_wave: int = 0


func process_run_result(result: Dictionary):
        pass # print("Обработка результатов забега: " + str(result))

        var lab = get_lab_data()
        var stats = get_statistics()

        # Прогрессия: опыт/задачи/трек от любого забега (кампания/выживание/башня/арена)
        Prog.on_run_result(result)

        # Цель вызова арены прочитана Зоной при сборе результата - дальше не нужна
        arena_target_wave = 0

        var reward = result.get("reward", 0.0)
        lab.biomass += reward
        pass # print("Добавлено биомассы: " + str(reward))

        _apply_campaign_result(result)

        # D21 Гильд-рейд: урон по боссу недели -> вклад/жетоны/чат
        if str(result.get("mode", "")) == "hunt" and bool(result.get("guild_boss", false)):
                var gd: int = int(result.get("boss_dmg_dealt", 0))
                if gd > 0 and current_save_data != null:
                        var gsyn: Dictionary = GuildSys.ensure(current_save_data)
                        var res_g: Dictionary = GuildSys.raid_damage(current_save_data, gsyn, gd)
                        GuildSys.after_raid(gsyn, gd)
                        GuildSys.note_raid(gsyn)
                        # Слен босса недели: +10 круток мутантов (обещано в чате)
                        if bool(res_g.get("slain", false)):
                                        grant_mutant_rolls(10, "гильд-босс повержен")
                        var hud_gr = get_tree().get_first_node_in_group("hud")
                        if hud_gr and hud_gr.has_method("show_reward_note"):
                                        hud_gr.show_reward_note("Гильд-рейд: +%d жетонов" % int(res_g.get("tokens", 0)))
                        var sm_gr = get_tree().get_first_node_in_group("sound_manager")
                        if sm_gr and sm_gr.has_method("play_sound"):
                                        sm_gr.play_sound("guild_coin", 0.7)

        # Выживание: рекорд пройденных волн
        if result.get("mode", "") == "survival":
                var waves_survived := int(result.get("waves_survived", 0))
                if waves_survived > stats.best_survival_wave:
                        stats.best_survival_wave = waves_survived
                        pass # print("Новый рекорд выживания: %d волн" % waves_survived)
                        # Задача 24: стингер нового рекорда
                        var sm_rec = get_tree().get_first_node_in_group("sound_manager")
                        if sm_rec and sm_rec.has_method("play_sound"):
                                        sm_rec.play_sound("record_new", 0.8)

                # D23 ВОЙНА: оборона Бункера - счёт в войну недели. Сезонный СП,
                # благословение арены и её счётчики войной не двигаются
                if war_defense_run:
                                war_defense_run = false
                                if current_save_data != null:
                                                var gw: Dictionary = GuildSys.ensure(current_save_data)
                                                GuildSys.ensure_week(current_save_data, gw)
                                                var wres: Dictionary = GuildSys.report_war_score(gw, waves_survived)
                                                save_to_active_slot()
                                                var hud_w = get_tree().get_first_node_in_group("hud")
                                                if hud_w and hud_w.has_method("show_reward_note") and not wres.is_empty():
                                                                if bool(wres.get("resolved", false)):
                                                                                hud_w.show_reward_note("⚔ Война %d-%d: %s" % [int(wres.get("my", 0)), int(wres.get("enemy", 0)), "ПОБЕДА!" if bool(wres.get("won", false)) else "проиграна"])
                                                                else:
                                                                                hud_w.show_reward_note("⚔ Попытка засчитана: %d волн. Соперник: %d" % [int(wres.get("my", 0)), int(wres.get("enemy", 0))])
                else:
                        # Благословение сезона (арена): +10% биомассы с волн выживания
                        if reward > 0.0:
                                var bless_bonus: float = reward * 0.10
                                lab.biomass += bless_bonus

                        # Пережитый выброс (v0.19.0 «БАЗАР»): успешный забег = +3 очка сезона
                        if bool(result.get("success", false)):
                                lab.season_points += 3
                                Prog.note_season_sp("blowouts", 3)

                        # Победы арены: вызовы/оборона; каждая 5-я победа = +1 крутка мутантов
                        if not arena_run_kind.is_empty():
                                if bool(result.get("success", false)):
                                        if arena_run_kind == "defense":
                                                lab.arena_wins_defense += 1
                                                lab.season_points += 10
                                                Prog.note_season_sp("arena_def", 10)
                                        else:
                                                lab.arena_wins_challenge += 1
                                                lab.season_points += 5
                                                Prog.note_season_sp("arena_ch", 5)
                                        var total_wins: int = lab.arena_wins_challenge + lab.arena_wins_defense
                                        if total_wins % 5 == 0:
                                                lab.gacha_rolls_mutants += 1
                        arena_run_kind = ""

        # Башня Монолита: звёзды этажа, награда этажа и открытие следующего
        if result.get("mode", "") == "tower" and current_save_data:
                var tower_floor := int(result.get("tower_floor", 0))
                if tower_floor >= 1:
                        var tower_stars: int = TowerData.evaluate_stars(tower_floor, result)
                        var star_key := str(tower_floor)
                        var old_stars: int = int(current_save_data.tower_stars.get(star_key, 0))
                        # Сводка для церемонии: звёзды считаются ДО обновления рекорда,
                        # иначе CeremonyOverlay показывает дефолтную 1 звезду
                        var tower_summary: Dictionary = {
                                "floor": tower_floor,
                                "stars": tower_stars,
                                "stars_before": old_stars,
                                "biomass": 0.0,
                                "mutant_rolls": 0,
                                "anomaly_rolls": 0,
                        }
                        if bool(result.get("success", false)):
                                # Награда этажа: биомасса + крутки обеих гач (+1 крутка
                                # за каждую звезду сверх первой)
                                var floor_rewards: Dictionary = TowerData.get_floor_rewards(tower_floor)
                                var star_rolls: int = maxi(0, tower_stars - 1) * TowerData.STAR_ROLL_BONUS
                                var mutant_rolls: int = int(floor_rewards.get("mutant_rolls", 0)) + star_rolls
                                var anomaly_rolls: int = int(floor_rewards.get("anomaly_rolls", 0))
                                var summary_biomass: float = float(floor_rewards.get("biomass", 0.0))
                                # Припять: премия радиационного фона к награде этажа (D3):
                                # этажи 81+ (Саркофаг) приносят x1.5 - риск оплачивается
                                if str(result.get("map", "procedural")) == "pripyat":
                                        summary_biomass *= RadiationData.get_effects(
                                                RadiationData.get_zone_for_level(tower_floor))["reward_mult"]
                                tower_summary["biomass"] = summary_biomass
                                tower_summary["mutant_rolls"] = mutant_rolls
                                tower_summary["anomaly_rolls"] = anomaly_rolls
                                lab.biomass += summary_biomass
                                if mutant_rolls > 0:
                                        grant_mutant_rolls(mutant_rolls, "этаж %d Башни" % tower_floor)
                                if anomaly_rolls > 0:
                                        grant_anomaly_rolls(anomaly_rolls, "этаж %d Башни" % tower_floor)
                                # Победа на открытом рубеже двигает рубеж Башни вперёд
                                if tower_floor >= current_save_data.tower_floor:
                                        current_save_data.tower_floor = mini(tower_floor + 1, TowerData.TOTAL_FLOORS)
                        else:
                                # Утешение при поражении: боевой доход забега (платится всегда)
                                tower_summary["biomass"] = float(result.get("reward", 0.0))
                        # Рекорд звёзд этажа обновляем ПОСЛЕ захвата stars_before
                        if tower_stars > old_stars:
                                current_save_data.tower_stars[star_key] = tower_stars
                        result["tower_summary"] = tower_summary

        stats.total_runs += 1
        var success = result.get("success", false)
        if success:
                stats.wins += 1
                pass # print("Победа")
        else:
                stats.losses += 1
                pass # print("Поражение")
        
        if result.has("artifacts_collected"):
                var artifacts = result["artifacts_collected"]
                for artifact in artifacts:
                        lab.add_artifact(str(artifact.get("type", "common")), int(artifact.get("value", 10)))
                pass # print("Добавлено артефактов: " + str(artifacts.size()))
        
        if result.has("statistics"):
                var run_stats = result["statistics"]
                stats.stalkers_killed += run_stats.get("stalkers_killed", 0)
                stats.anomalies_created += run_stats.get("anomalies_created", 0)
                stats.mutants_created += run_stats.get("mutants_created", 0)
                stats.artifacts_stolen += run_stats.get("artifacts_stolen", 0)
                stats.biomass_earned += run_stats.get("biomass_earned", 0)
                stats.biomass_spent += run_stats.get("biomass_spent", 0)
        
        lab.run_number += 1
        pass # print("Номер забега: " + str(lab.run_number))

        save_to_active_slot()

        # Результат для панели итогов в лаборатории (забирается и снимается там)
        get_tree().root.set_meta("last_run_result", result)

        Signals.run_ended.emit(lab.run_number - 1, success, reward)


func purchase_upgrade(upgrade_type: String, cost: float) -> bool:
        var lab = get_lab_data()

        # Расширенные тиры открываются прогрессом кампании
        if not lab.is_next_level_unlocked(upgrade_type, get_campaign_level()):
                pass # print("Улучшение %s откроется на уровне кампании %d" % [
                        # upgrade_type, lab.get_next_unlock_campaign_level(upgrade_type)])
                return false

        if lab.biomass < cost:
                pass # print("Недостаточно биомассы для " + upgrade_type + " (нужно: " + str(cost) + ", есть: " + str(lab.biomass) + ")")
                return false
        
        lab.biomass -= cost
        lab.purchase_upgrade(upgrade_type)
        
        pass # print("Куплено улучшение: " + upgrade_type + " за " + str(cost))
        
        save_to_active_slot()
        
        return true


func exchange_artifact(artifact_type: String, value: int) -> bool:
        var lab = get_lab_data()
        
        if lab.remove_artifact(artifact_type):
                lab.biomass += value
                pass # print("Обменян артефакт " + artifact_type + " на " + str(value) + " биомассы")
                save_to_active_slot()
                return true
        
        pass # print("Не удалось обменять артефакт " + artifact_type)
        return false


func exchange_all_artifacts(rarity: String) -> int:
        var lab = get_lab_data()
        var total = lab.exchange_all_of_rarity(rarity)
        
        if total > 0:
                lab.biomass += total
                pass # print("Обменяны все артефакты редкости " + rarity + " на " + str(total) + " биомассы")
                save_to_active_slot()
        else:
                pass # print("Нет артефактов редкости " + rarity + " для обмена")
        
        return total


func get_current_save_data():
        return current_save_data


func is_game_running() -> bool:
        return not is_in_lab and not is_loading


func get_current_scene() -> String:
        return current_scene_name


func reset_game():
        pass # print("Сброс игры")
        current_save_data = null
        is_in_lab = true
        is_loading = false
        current_scene_name = ""
