# data/mutant_roles_data.gd
extends RefCounted
class_name MutantRoles

## Роли мутантов, ауры поддержки и 8 новых видов (спека D20).
## Новые виды = re-колор базовой модели + ПАССИВНАЯ аура/эффект.

enum Role { DMG, TANK, HEAL, BUFF, CONTROL }

## Роли существующих видов (тег для карточек/кодекса)
const ROLES := {
	"zombie": Role.DMG, "dog_mutant": Role.DMG, "flesh": Role.TANK,
	"snork_mutant": Role.DMG, "pseudodog": Role.DMG, "poltergeist": Role.CONTROL,
	"controller_mutant": Role.CONTROL, "bloodsucker": Role.DMG,
	"chimera": Role.DMG, "pseudogiant": Role.TANK,
	"gniloy_zombie": Role.DMG, "besheniy_pes": Role.DMG,
	"tuhlaya_plot": Role.TANK, "tolstaya_plot": Role.TANK,
	"brodyashiy_snork": Role.DMG, "dvoroviy_pes": Role.DMG,
	"alpha_pseudodog": Role.DMG, "ash_snork": Role.DMG,
	"obsidian_controller": Role.CONTROL, "ten_pseudodog": Role.DMG,
	"lutiy_pseudodog": Role.DMG, "nochnoy_krovosos": Role.DMG,
	"psi_controller": Role.CONTROL, "krovaviy_snork": Role.DMG,
	"mercayushiy_poltergeist": Role.CONTROL, "crimson_chimera": Role.DMG,
	"obsidian_titan": Role.TANK,
	# Новые виды (D20)
	"mohovik": Role.HEAL, "tsveten": Role.HEAL, "zhivitsa": Role.HEAL,
	"zaveden": Role.BUFF, "vikhor": Role.BUFF, "shorokh": Role.BUFF,
	"leden": Role.CONTROL, "guden": Role.CONTROL,
	# 8 оригиналов (задача 43): ключи = enum Role как строки
	"kremen": Role.TANK, "rzhavnik": Role.TANK,
	"sporonosets": Role.HEAL, "chrevo": Role.HEAL,
	"iskropluy": Role.DMG, "kosar": Role.DMG,
	"mayak": Role.BUFF, "horovod": Role.BUFF,
	# Волна 3 (10.11): по 2 на роль к волне 2
	"vagonchik": Role.TANK, "zatvor": Role.TANK,
	"plakun": Role.HEAL, "nastoinik": Role.HEAL,
	"plevun": Role.DMG, "poluden": Role.DMG,
	"kostrovik": Role.BUFF, "zvonar": Role.BUFF,
}

## Ауры/эффекты новых видов (исполнитель - components/aura_component.gd)
const AURAS := {
	"mohovik": {"radius": 8.0, "heal_pct": 0.03},
	"tsveten": {"radius": 10.0, "pulse": {"heal_pct": 0.12, "targets": 2, "cd": 6.0}},
	"zhivitsa": {"radius": 0.0, "beam": {"heal_pct": 0.25, "cd": 10.0}},
	"zaveden": {"radius": 10.0, "dmg_pct": 0.15},
	"vikhor": {"radius": 10.0, "speed_pct": 0.20},
	"shorokh": {"radius": 10.0, "atk_speed_pct": 0.15},
	"leden": {"freeze": {"cd": 8.0, "t": 1.5, "r": 8.0}},
	"guden": {"fear": {"cd": 8.0, "r": 6.0, "push": 3.0}},
}

## 8 ОРИГИНАЛЬНЫХ мутантов (задача 43, помощник): свои модели+клипы,
## роли под пачки ТАНИ/ЛЕЧ/УРОН/БАФ. scene_of - база-сцена спавна
const NEW_ORIGINALS := {
	"kremen": {"name_ru": "Кремень", "name_en": "Flintstone", "role": "TANK",
		"rarity": "uncommon", "gate": 12, "cost": 130.0, "hp": 2.0, "dmg": 0.6, "speed": 0.85, "scene": "flesh"},
	"rzhavnik": {"name_ru": "Ржавник", "name_en": "Rustman", "role": "TANK",
		"rarity": "rare", "gate": 26, "cost": 160.0, "hp": 1.8, "dmg": 0.8, "speed": 0.95, "scene": "flesh"},
	"sporonosets": {"name_ru": "Спороносец", "name_en": "Sporobearer", "role": "HEAL",
		"rarity": "uncommon", "gate": 16, "cost": 140.0, "hp": 1.0, "dmg": 0.5, "speed": 0.95, "scene": "zombie"},
	"chrevo": {"name_ru": "Чрево", "name_en": "Wombbeast", "role": "HEAL",
		"rarity": "epic", "gate": 34, "cost": 180.0, "hp": 1.2, "dmg": 0.6, "speed": 0.85, "scene": "zombie"},
	"iskropluy": {"name_ru": "Искроплюй", "name_en": "Spitspark", "role": "DMG",
		"rarity": "rare", "gate": 22, "cost": 150.0, "hp": 0.85, "dmg": 1.45, "speed": 1.1, "scene": "pseudodog"},
	"kosar": {"name_ru": "Косарь", "name_en": "Reaper", "role": "DMG",
		"rarity": "legendary", "gate": 46, "cost": 220.0, "hp": 0.9, "dmg": 1.6, "speed": 1.15, "scene": "bloodsucker"},
	"mayak": {"name_ru": "Маяк", "name_en": "Beacon", "role": "BUFF",
		"rarity": "uncommon", "gate": 14, "cost": 120.0, "hp": 1.0, "dmg": 0.55, "speed": 0.9, "scene": "snork_mutant"},
	"horovod": {"name_ru": "Хоровод", "name_en": "Roundel", "role": "BUFF",
		"rarity": "legendary", "gate": 44, "cost": 220.0, "hp": 1.1, "dmg": 0.7, "speed": 1.0, "scene": "snork_mutant"},
	# Волна 3 (помощник 10.11): ригы по силуэту, сцена = база роли
	"vagonchik": {"name_ru": "Вагончик", "name_en": "Wagon", "role": "TANK",
		"rarity": "epic", "gate": 38, "cost": 180.0, "hp": 2.2, "dmg": 0.5, "speed": 0.8, "scene": "flesh"},
	"zatvor": {"name_ru": "Затвор", "name_en": "Bulwark", "role": "TANK",
		"rarity": "rare", "gate": 24, "cost": 160.0, "hp": 1.9, "dmg": 0.7, "speed": 0.9, "scene": "flesh"},
	"plakun": {"name_ru": "Плакун", "name_en": "Weeper", "role": "HEAL",
		"rarity": "rare", "gate": 20, "cost": 150.0, "hp": 1.0, "dmg": 0.5, "speed": 0.9, "scene": "zombie"},
	"nastoinik": {"name_ru": "Настойник", "name_en": "Infuser", "role": "HEAL",
		"rarity": "epic", "gate": 36, "cost": 180.0, "hp": 1.1, "dmg": 0.55, "speed": 0.9, "scene": "zombie"},
	"plevun": {"name_ru": "Плевун", "name_en": "Spitter", "role": "DMG",
		"rarity": "epic", "gate": 32, "cost": 180.0, "hp": 0.95, "dmg": 1.4, "speed": 1.0, "scene": "pseudodog"},
	"poluden": {"name_ru": "Полуденник", "name_en": "Noonmask", "role": "DMG",
		"rarity": "legendary", "gate": 48, "cost": 220.0, "hp": 0.85, "dmg": 1.7, "speed": 1.2, "scene": "bloodsucker"},
	"kostrovik": {"name_ru": "Костровик", "name_en": "Bonfire", "role": "BUFF",
		"rarity": "rare", "gate": 28, "cost": 150.0, "hp": 0.95, "dmg": 0.6, "speed": 1.05, "scene": "snork_mutant"},
	"zvonar": {"name_ru": "Звонарь", "name_en": "Bellringer", "role": "BUFF",
		"rarity": "uncommon", "gate": 14, "cost": 120.0, "hp": 1.05, "dmg": 0.5, "speed": 0.95, "scene": "snork_mutant"},
}


## Оригинал ли это
static func is_original(type: String) -> bool:
	return NEW_ORIGINALS.has(type)


## Данные оригинала (пусто = не оригинал)
static func original_of(type: String) -> Dictionary:
	return NEW_ORIGINALS.get(type, {})


## Базовые показатели для карточек/тултипов (по первому подвиду из скриптов
## сущностей). Только UI-справка: бой считает точнее (подвид+кампания+перки).
const BASE_STATS := {
	"dog_mutant": {"hp": 50.0, "dmg": 8.0},
	"flesh": {"hp": 200.0, "dmg": 15.0},
	"snork_mutant": {"hp": 120.0, "dmg": 30.0},
	"bloodsucker": {"hp": 100.0, "dmg": 30.0},
	"pseudodog": {"hp": 120.0, "dmg": 25.0},
	"pseudogiant": {"hp": 400.0, "dmg": 45.0},
	"chimera": {"hp": 250.0, "dmg": 30.0},
	"controller_mutant": {"hp": 80.0, "dmg": 20.0},
	"poltergeist": {"hp": 60.0, "dmg": 30.0},
	"zombie": {"hp": 180.0, "dmg": 10.0},
	# оригиналы: база 100 ХП/20 урона x их множители (UI-справка)
	"kremen": {"hp": 200.0, "dmg": 12.0},
	"rzhavnik": {"hp": 180.0, "dmg": 16.0},
	"sporonosets": {"hp": 100.0, "dmg": 10.0},
	"chrevo": {"hp": 120.0, "dmg": 12.0},
	"iskropluy": {"hp": 85.0, "dmg": 29.0},
	"kosar": {"hp": 90.0, "dmg": 32.0},
	"mayak": {"hp": 100.0, "dmg": 11.0},
	"horovod": {"hp": 110.0, "dmg": 14.0},
	# волна 3
	"vagonchik": {"hp": 220.0, "dmg": 10.0},
	"zatvor": {"hp": 190.0, "dmg": 14.0},
	"plakun": {"hp": 100.0, "dmg": 10.0},
	"nastoinik": {"hp": 110.0, "dmg": 11.0},
	"plevun": {"hp": 95.0, "dmg": 28.0},
	"poluden": {"hp": 85.0, "dmg": 34.0},
	"kostrovik": {"hp": 95.0, "dmg": 12.0},
	"zvonar": {"hp": 105.0, "dmg": 10.0},
}

## 8 новых видов: база-модель, тинт, гейт кольцами, цена боя, редкость пула
const NEW_SPECIES := {	"mohovik": {"base": "flesh", "name_ru": "Моховик", "name_en": "Mossback",
		"tint": [0.55, 0.85, 0.45], "rar": "uncommon", "cost": 120.0, "gate": 20,
		"hp": 1.15, "dmg": 0.8, "speed": 0.9},
	"tsveten": {"base": "poltergeist", "name_ru": "Цветень", "name_en": "Bloomwraith",
		"tint": [0.85, 0.65, 1.0], "rar": "rare", "cost": 150.0, "gate": 28,
		"hp": 0.9, "dmg": 0.7, "speed": 1.0},
	"zhivitsa": {"base": "bloodsucker", "name_ru": "Живица", "name_en": "Resiner",
		"tint": [0.5, 0.95, 0.5], "rar": "rare", "cost": 180.0, "gate": 36,
		"hp": 1.0, "dmg": 0.75, "speed": 1.05},
	"zaveden": {"base": "controller_mutant", "name_ru": "Заведень", "name_en": "Kindler",
		"tint": [1.0, 0.8, 0.55], "rar": "uncommon", "cost": 140.0, "gate": 24,
		"hp": 1.0, "dmg": 0.7, "speed": 0.95},
	"vikhor": {"base": "pseudodog", "name_ru": "Вихорь", "name_en": "Gusthound",
		"tint": [0.9, 0.93, 1.0], "rar": "uncommon", "cost": 120.0, "gate": 22,
		"hp": 0.9, "dmg": 0.7, "speed": 1.25},
	"shorokh": {"base": "snork_mutant", "name_ru": "Шорох", "name_en": "Rustler",
		"tint": [0.72, 0.74, 0.7], "rar": "uncommon", "cost": 130.0, "gate": 30,
		"hp": 1.0, "dmg": 0.85, "speed": 1.1},
	"leden": {"base": "dog_mutant", "name_ru": "Ледень", "name_en": "Frostbite",
		"tint": [0.6, 0.85, 1.0], "rar": "uncommon", "cost": 100.0, "gate": 18,
		"hp": 0.95, "dmg": 0.9, "speed": 1.1},
	"guden": {"base": "zombie", "name_ru": "Гудень", "name_en": "Droner",
		"tint": [0.35, 0.38, 0.55], "rar": "rare", "cost": 160.0, "gate": 34,
		"hp": 1.2, "dmg": 0.6, "speed": 0.85},
}


static func role_of(type: String) -> int:
	return int(ROLES.get(type, Role.DMG))


static func role_tag(type: String) -> String:
	match role_of(type):
		Role.HEAL: return "ЛЕЧ"
		Role.BUFF: return "БАФ"
		Role.CONTROL: return "КОНТР"
		Role.TANK: return "ТАНК"
		_: return "УРОН"


static func is_new_species(type: String) -> bool:
	return NEW_SPECIES.has(type)


static func species_of(type: String) -> Dictionary:
	return NEW_SPECIES.get(type, {})


## Базовый вид для карточки-арта (у новых видов арт базы)
static func card_base_of(type: String) -> String:
	if NEW_SPECIES.has(type):
		return str(NEW_SPECIES[type]["base"])
	return type


## Показатели для UI (карточка/тултип): база x звёзды x эксклюзив x новый вид.
## Тот же порядок множителей, что в spawn_manager.
static func display_stats(type: String, stars: int = 1, awaken: int = 0) -> Dictionary:
	# оригиналы (задача 43): статы из NEW_ORIGINALS напрямую
	if NEW_ORIGINALS.has(type):
		var st: Dictionary = NEW_ORIGINALS[type]
		var m2: float = LabData.get_star_stat_mult(stars, awaken)
		return {"hp": float(st["hp"]) * m2, "dmg": float(st["dmg"]) * m2}
	var base_t: String = type
	var ex: Dictionary = GachaData.get_exclusive(type)
	if not ex.is_empty() and ex.has("base"):
		base_t = str(ex["base"])
	elif NEW_SPECIES.has(type):
		base_t = str(NEW_SPECIES[type]["base"])
	var st: Dictionary = BASE_STATS.get(base_t, {"hp": 100.0, "dmg": 20.0})
	var m: float = LabData.get_star_stat_mult(stars, awaken)
	var hp: float = float(st["hp"]) * m
	var dmg: float = float(st["dmg"]) * m
	if not ex.is_empty():
		hp *= float(ex.get("hp", 1.0))
		dmg *= float(ex.get("dmg", 1.0))
	if NEW_SPECIES.has(type):
		hp *= float(NEW_SPECIES[type].get("hp", 1.0))
		dmg *= float(NEW_SPECIES[type].get("dmg", 1.0))
	return {"hp": hp, "dmg": dmg}

# ==================== ПАЧКИ ====================

const PACK_SIZE: int = 9
const PACK_UNLOCK_CYCLES: Array[int] = [3, 5, 7]   # циклы NG+, открывающие пачки 2/3/4
const AURA_STACK_CAP: int = 2


## Сколько пачек открыто (1 базовая + по циклам NG+)
static func packs_open(cycle: int) -> int:
	var n := 1
	for c in PACK_UNLOCK_CYCLES:
		if cycle >= int(c):
			n += 1
	return n
