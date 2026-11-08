# data/arena_tasks_data.gd
extends RefCounted
class_name ArenaTasksData

## ЗАДАЧИ СЕЗОНА АРЕНЫ (пополнение 09.11.2026: было 4 - владельцу мало).
## Одна таблица - одно место правки баланса. UI (lab_controller) и выдача
## (_on_arena_claim) читают её генериком: добавил строку - задача в игре.
## stat - что меряем:
##   runs        вызовы за всё время (statistics.total_runs)
##   season_wins победы сезона: вызовы + оборона (сбрасаются ролловером)
##   def_wins    победы обороной за сезон
##   season_wave рекорд волн текущего сезона (arena_season_waves)
##   kills       сталкеров перебито за всё время (statistics.stalkers_killed)
##   artifacts   артефакты в хранилище (won_artifacts)
##   squad       мутантов в отряде (unlocked_mutants)
## rew: "mut"/"ano" - крутки гачи, "bio" - биомасса. sp - очки сезона (СП).
const TASKS := [
	{"key": "arena.task_calls1", "stat": "runs", "goal": 1, "rew": "mut", "n": 3, "sp": 5},
	{"key": "arena.task_calls5", "stat": "runs", "goal": 5, "rew": "mut", "n": 5, "sp": 5},
	{"key": "arena.task_wins3", "stat": "season_wins", "goal": 3, "rew": "mut", "n": 8, "sp": 10},
	{"key": "arena.task_wins", "stat": "season_wins", "goal": 10, "rew": "mut", "n": 10, "sp": 10},
	{"key": "arena.task_wins25", "stat": "season_wins", "goal": 25, "rew": "mut", "n": 25, "sp": 15},
	{"key": "arena.task_wave15", "stat": "season_wave", "goal": 15, "rew": "mut", "n": 5, "sp": 5},
	{"key": "arena.task_wave", "stat": "season_wave", "goal": 30, "rew": "mut", "n": 15, "sp": 15},
	{"key": "arena.task_wave50", "stat": "season_wave", "goal": 50, "rew": "mut", "n": 30, "sp": 15},
	{"key": "arena.task_kills100", "stat": "kills", "goal": 100, "rew": "bio", "n": 10000, "sp": 5},
	{"key": "arena.task_kills", "stat": "kills", "goal": 500, "rew": "bio", "n": 50000, "sp": 10},
	{"key": "arena.task_kills1500", "stat": "kills", "goal": 1500, "rew": "bio", "n": 150000, "sp": 15},
	{"key": "arena.task_def3", "stat": "def_wins", "goal": 3, "rew": "mut", "n": 10, "sp": 10},
	{"key": "arena.task_art5", "stat": "artifacts", "goal": 5, "rew": "ano", "n": 5, "sp": 10},
	{"key": "arena.task_squad6", "stat": "squad", "goal": 6, "rew": "ano", "n": 5, "sp": 10},
]


## Значение статистики задачи из контекста арены
static func stat_value(stat: String, ctx: Dictionary) -> int:
	return int(ctx.get(stat, 0))


## 1234567 -> "1 234 567" (группировка пробелами для био-наград)
static func fmt_num(n: int) -> String:
	var s: String = str(n)
	var out := ""
	while s.length() > 3:
		out = " " + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out


## Текст награды задачи (крутки мут/аном, биомасса)
static func reward_text(t: Dictionary) -> String:
	match str(t["rew"]):
		"bio":
			return Loc.t("arena.rew_bio", {"n": fmt_num(int(t["n"]))})
		"ano":
			return Loc.t("arena.rew_anom", {"n": int(t["n"])})
		_:
			return Loc.t("arena.rew_rolls", {"n": int(t["n"])})
