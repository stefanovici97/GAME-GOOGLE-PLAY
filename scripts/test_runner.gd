extends SceneTree

var failed := false
var checks := 0


func _init() -> void:
	_test_level_catalog()
	_test_game_state()
	if failed:
		quit(1)
	else:
		print("all-tests-passed (%d checks)" % checks)
		quit(0)


func _test_level_catalog() -> void:
	var catalog := preload("res://scripts/data/level_catalog.gd").new()
	catalog._ready()
	_assert(catalog.get_total_levels() == 100, "total levels must be 100")
	var worlds := catalog.get_worlds()
	_assert(worlds.size() == 9, "must have 9 worlds")
	var level_1 := catalog.get_level(1)
	_assert(int(level_1.get("id", 0)) == 1, "level 1 id mismatch")
	_assert(level_1.has("layout"), "level 1 missing layout")
	_assert((level_1.get("layout", {}) as Dictionary).has("platforms"), "layout missing platforms")
	var level_100 := catalog.get_level(100)
	_assert(int(level_100.get("id", 0)) == 100, "level 100 id mismatch")
	var world9 := catalog.get_world(9)
	_assert(str(world9.get("name", "")) == "The Core", "world 9 should be The Core")


func _test_game_state() -> void:
	var state := preload("res://scripts/autoload/game_state.gd").new()
	state._create_default_save()
	state._merge_loaded_data({})
	state.start_run(1)
	state.note_hoop_collected()
	state.set_combo(5)
	var result := state.finish_run(1)
	_assert(int(result.get("level_id", 0)) == 1, "finish_run level id mismatch")
	_assert(int(state.get_highest_unlocked_level()) >= 2, "level unlock progression failed")
	_assert(state.get_skin_catalog().size() >= 8, "skin catalog unexpectedly small")
	_assert(state.get_active_daily_challenges().size() == 3, "daily challenges should return 3 entries")


func _assert(cond: bool, message: String) -> void:
	checks += 1
	if not cond:
		failed = true
		push_error("TEST FAILED: %s" % message)
