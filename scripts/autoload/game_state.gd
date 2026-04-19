extends Node

signal save_data_changed
signal settings_changed
signal mission_progressed(mission_id: String, progress: float)

const SAVE_PATH := "user://bounce_legacy_save.json"
const CORE_WATER := "water"
const CORE_FIRE := "fire"
const CORE_ENERGY := "energy"

const DEFAULT_SETTINGS := {
	"music_volume": 0.75,
	"sfx_volume": 0.9,
	"vibration": true,
	"motion_blur": true,
	"screen_shake": true,
	"show_damage_flash": true,
	"assist_mode": false
}

const SKIN_CATALOG := [
	{"id": "default_water", "name": "Water Core", "core": CORE_WATER, "price": 0, "unlock_level": 1},
	{"id": "default_fire", "name": "Fire Core", "core": CORE_FIRE, "price": 0, "unlock_level": 8},
	{"id": "default_energy", "name": "Energy Core", "core": CORE_ENERGY, "price": 0, "unlock_level": 18},
	{"id": "ice_core", "name": "Ice Core", "core": CORE_WATER, "price": 99, "unlock_level": 28},
	{"id": "plasma_core", "name": "Plasma Core", "core": CORE_ENERGY, "price": 99, "unlock_level": 42},
	{"id": "gold_core", "name": "Gold Core", "core": CORE_FIRE, "price": 99, "unlock_level": 100},
	{"id": "glitch_core", "name": "Glitch Core", "core": CORE_ENERGY, "price": 149, "unlock_level": 65},
	{"id": "golden_ball", "name": "Golden Ball", "core": CORE_FIRE, "price": 99, "unlock_level": 100},
	{"id": "crystal_ball", "name": "Crystal Ball", "core": CORE_WATER, "price": 99, "unlock_level": 40},
	{"id": "flame_ball", "name": "Flame Ball", "core": CORE_FIRE, "price": 99, "unlock_level": 50},
	{"id": "galaxy_ball", "name": "Galaxy Ball", "core": CORE_ENERGY, "price": 99, "unlock_level": 70},
	{"id": "retro_ball", "name": "Retro Ball", "core": CORE_WATER, "price": 99, "unlock_level": 30}
]

var selected_level_id := 1
var active_run: Dictionary = {}
var save_data := {}
var has_remove_ads := false
var assist_mode_enabled := false

func _ready() -> void:
	_create_default_save()
	load_game()
	_refresh_daily_challenges()

func _create_default_save() -> void:
	save_data = {
		"version": 1,
		"highest_unlocked_level": 1,
		"selected_core": CORE_WATER,
		"selected_skin": "default_water",
		"owned_skins": ["default_water"],
		"completed_levels": {},
		"perfect_levels": {},
		"best_times": {},
		"deaths": 0,
		"settings": DEFAULT_SETTINGS.duplicate(true),
		"coins": 0,
		"time_crystals": 0,
		"season_pass": {"active": false, "tier": 0, "xp": 0, "season_id": "S1"},
		"daily_streak": 0,
		"achievements": {},
		"mission_progress": {},
		"utility_inventory": {
			"life_refill": 0,
			"infinite_lives_minutes": 0,
			"level_skip_token": 0,
			"time_crystal_pack": 0
		},
		"session": {
			"last_daily_stamp": "",
			"runs_today": 0
		}
	}

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		save_game()
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed := JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		_merge_loaded_data(parsed)
	save_data_changed.emit()

func _merge_loaded_data(loaded: Dictionary) -> void:
	var defaults := save_data.duplicate(true)
	for k in loaded.keys():
		defaults[k] = loaded[k]
	if not defaults.has("settings"):
		defaults["settings"] = DEFAULT_SETTINGS.duplicate(true)
	else:
		for s in DEFAULT_SETTINGS.keys():
			if not defaults["settings"].has(s):
				defaults["settings"][s] = DEFAULT_SETTINGS[s]
	save_data = defaults
	has_remove_ads = bool(save_data.get("has_remove_ads", false))
	assist_mode_enabled = bool(save_data.get("assist_mode_enabled", false))
	for skin in SKIN_CATALOG:
		var unlock_level: int = skin.get("unlock_level", 9999)
		if save_data["highest_unlocked_level"] >= unlock_level and not has_skin(skin["id"]):
			save_data["owned_skins"].append(skin["id"])

func save_game() -> void:
	save_data["has_remove_ads"] = has_remove_ads
	save_data["assist_mode_enabled"] = assist_mode_enabled
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(save_data))
	save_data_changed.emit()

func set_selected_level(level_id: int) -> void:
	selected_level_id = max(1, level_id)

func get_selected_level() -> int:
	return selected_level_id

func get_selected_core() -> String:
	return str(save_data.get("selected_core", CORE_WATER))

func set_selected_core(core: String) -> void:
	if core not in [CORE_WATER, CORE_FIRE, CORE_ENERGY]:
		return
	save_data["selected_core"] = core
	save_game()

func cycle_core(step: int = 1) -> String:
	var cores := [CORE_WATER, CORE_FIRE, CORE_ENERGY]
	var current := get_selected_core()
	var idx := cores.find(current)
	if idx == -1:
		idx = 0
	idx = posmod(idx + step, cores.size())
	set_selected_core(cores[idx])
	return cores[idx]

func get_highest_unlocked_level() -> int:
	return int(save_data.get("highest_unlocked_level", 1))

func is_level_unlocked(level_id: int) -> bool:
	return level_id <= get_highest_unlocked_level()

func mark_level_completed(level_id: int, clear_time: float, deaths_in_run: int, hoops_collected: int, hoop_target: int, used_core: String) -> void:
	var completed: Dictionary = save_data.get("completed_levels", {})
	completed[str(level_id)] = true
	save_data["completed_levels"] = completed

	var best_times: Dictionary = save_data.get("best_times", {})
	var key := str(level_id)
	if not best_times.has(key) or clear_time < float(best_times[key]):
		best_times[key] = clear_time
	save_data["best_times"] = best_times

	var perfect := deaths_in_run == 0 and hoops_collected >= hoop_target
	if perfect:
		var perfect_levels: Dictionary = save_data.get("perfect_levels", {})
		perfect_levels[key] = true
		save_data["perfect_levels"] = perfect_levels
		add_currency("coins", 15)

	var highest := max(get_highest_unlocked_level(), level_id + 1)
	save_data["highest_unlocked_level"] = min(highest, LevelCatalog.get_total_levels())
	add_currency("coins", 10)
	update_mission_progress("complete_levels", 1)
	update_mission_progress("complete_with_core_%s" % used_core, 1)
	if perfect:
		update_mission_progress("perfect_runs", 1)

	for skin in SKIN_CATALOG:
		var unlock_level: int = skin.get("unlock_level", 9999)
		if save_data["highest_unlocked_level"] >= unlock_level and not has_skin(skin["id"]):
			save_data["owned_skins"].append(skin["id"])

	save_game()

func register_death() -> void:
	save_data["deaths"] = int(save_data.get("deaths", 0)) + 1
	update_mission_progress("total_deaths", 1)
	save_game()

func has_skin(skin_id: String) -> bool:
	return skin_id in save_data.get("owned_skins", [])

func get_selected_skin() -> String:
	return str(save_data.get("selected_skin", "default_water"))

func equip_skin(skin_id: String) -> bool:
	if not has_skin(skin_id):
		return false
	save_data["selected_skin"] = skin_id
	save_game()
	return true

func unlock_skin(skin_id: String) -> void:
	if has_skin(skin_id):
		return
	save_data["owned_skins"].append(skin_id)
	save_game()

func buy_skin_with_coins(skin_id: String) -> bool:
	for skin in SKIN_CATALOG:
		if skin["id"] != skin_id:
			continue
		if has_skin(skin_id):
			return true
		var price: int = int(skin.get("price", 0))
		if price <= 0:
			unlock_skin(skin_id)
			return true
		if not spend_currency("coins", price):
			return false
		unlock_skin(skin_id)
		return true
	return false

func add_currency(currency: String, amount: int) -> void:
	save_data[currency] = int(save_data.get(currency, 0)) + amount

func spend_currency(currency: String, amount: int) -> bool:
	var current := int(save_data.get(currency, 0))
	if current < amount:
		return false
	save_data[currency] = current - amount
	save_game()
	return true

func get_setting(name: String, fallback):
	var s: Dictionary = save_data.get("settings", {})
	return s.get(name, fallback)

func set_setting(name: String, value) -> void:
	var s: Dictionary = save_data.get("settings", {})
	s[name] = value
	save_data["settings"] = s
	save_game()
	settings_changed.emit()

func reset_progress() -> void:
	_create_default_save()
	save_game()

func start_run(level_id: int) -> void:
	active_run = {
		"level_id": level_id,
		"core": get_selected_core(),
		"deaths": 0,
		"hoops_collected": 0,
		"start_ms": Time.get_ticks_msec(),
		"combo": 0,
		"best_combo": 0
	}

func note_run_death() -> void:
	if active_run.is_empty():
		return
	active_run["deaths"] = int(active_run["deaths"]) + 1
	register_death()

func note_hoop_collected() -> void:
	if active_run.is_empty():
		return
	active_run["hoops_collected"] = int(active_run["hoops_collected"]) + 1
	update_mission_progress("collect_hoops", 1)

func set_combo(value: int) -> void:
	if active_run.is_empty():
		return
	active_run["combo"] = max(0, value)
	active_run["best_combo"] = max(int(active_run["best_combo"]), int(active_run["combo"]))
	if value > 0 and value % 5 == 0:
		update_mission_progress("combo_chain", 1)

func finish_run(hoop_target: int) -> Dictionary:
	if active_run.is_empty():
		return {}
	var elapsed := max(0.001, float(Time.get_ticks_msec() - int(active_run["start_ms"])) / 1000.0)
	var result := {
		"level_id": int(active_run["level_id"]),
		"time": elapsed,
		"deaths": int(active_run["deaths"]),
		"hoops_collected": int(active_run["hoops_collected"]),
		"core": str(active_run["core"]),
		"best_combo": int(active_run["best_combo"])
	}
	mark_level_completed(result["level_id"], result["time"], result["deaths"], result["hoops_collected"], hoop_target, result["core"])
	active_run = {}
	return result

func is_level_completed(level_id: int) -> bool:
	var completed: Dictionary = save_data.get("completed_levels", {})
	return completed.get(str(level_id), false)

func is_level_perfect(level_id: int) -> bool:
	var perfect: Dictionary = save_data.get("perfect_levels", {})
	return perfect.get(str(level_id), false)

func get_best_time(level_id: int) -> float:
	var best_times: Dictionary = save_data.get("best_times", {})
	return float(best_times.get(str(level_id), 0.0))

func get_skin_catalog() -> Array:
	return SKIN_CATALOG

func get_active_daily_challenges() -> Array:
	var missions := []
	var progress: Dictionary = save_data.get("mission_progress", {})
	var seed := _daily_seed()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var goals := [
		{"id": "daily_no_death", "label": "Complete 3 levels with zero deaths", "target": 3},
		{"id": "daily_speed", "label": "Beat 2 levels under target time", "target": 2},
		{"id": "daily_fire", "label": "Complete 4 levels as Fire Core", "target": 4},
		{"id": "daily_energy", "label": "Collect 30 hoops", "target": 30},
		{"id": "daily_precision", "label": "Reach combo streak 10+ twice", "target": 2}
	]
	goals.shuffle()
	for i in 3:
		var g: Dictionary = goals[i]
		var p := float(progress.get(g["id"], 0))
		missions.append({
			"id": g["id"],
			"label": g["label"],
			"target": g["target"],
			"progress": p,
			"complete": p >= float(g["target"])
		})
	return missions

func update_mission_progress(mission_id: String, amount: float) -> void:
	var progress: Dictionary = save_data.get("mission_progress", {})
	progress[mission_id] = float(progress.get(mission_id, 0.0)) + amount
	save_data["mission_progress"] = progress
	mission_progressed.emit(mission_id, float(progress[mission_id]))

func register_session_run() -> void:
	var s: Dictionary = save_data.get("session", {})
	s["runs_today"] = int(s.get("runs_today", 0)) + 1
	save_data["session"] = s

func _daily_seed() -> int:
	var dt := Time.get_datetime_dict_from_system()
	return int(dt["year"]) * 10000 + int(dt["month"]) * 100 + int(dt["day"])

func _refresh_daily_challenges() -> void:
	var stamp := Time.get_date_string_from_system()
	var session: Dictionary = save_data.get("session", {})
	if session.get("last_daily_stamp", "") == stamp:
		return
	session["last_daily_stamp"] = stamp
	session["runs_today"] = 0
	save_data["session"] = session
	save_data["mission_progress"] = {}
	save_game()
