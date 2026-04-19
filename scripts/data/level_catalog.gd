extends Node
class_name LevelCatalog

const TOTAL_LEVELS := 100

const WORLD_DEFS := [
	{
		"id": 1,
		"name": "Bounce Meadows",
		"vibe": "Tutorial / Nostalgia Zone",
		"biome": "NEON_VOID",
		"level_start": 1,
		"level_end": 12,
		"mechanics": ["basic_bouncing", "hoops", "simple_candles"],
		"boss": "Giant Spider"
	},
	{
		"id": 2,
		"name": "Crystal Caverns",
		"vibe": "Dark crystal chambers",
		"biome": "ENERGY_GRID",
		"level_start": 13,
		"level_end": 24,
		"mechanics": ["dark_vision", "crystal_spikes", "glow_spiders"],
		"boss": "Crystal Golem"
	},
	{
		"id": 3,
		"name": "Sunken Ruins",
		"vibe": "Ancient flooded temples",
		"biome": "AQUA_DEPTHS",
		"level_start": 25,
		"level_end": 36,
		"mechanics": ["water_physics", "currents", "enlarge_shrink"],
		"boss": "Leviathan"
	},
	{
		"id": 4,
		"name": "Gear Fortress",
		"vibe": "Industrial speed gauntlet",
		"biome": "ENERGY_GRID",
		"level_start": 37,
		"level_end": 48,
		"mechanics": ["speed_blocks", "conveyors", "timed_doors"],
		"boss": "Gear Guardian"
	},
	{
		"id": 5,
		"name": "Void Edge",
		"vibe": "Anti-gravity anomalies",
		"biome": "NEON_VOID",
		"level_start": 49,
		"level_end": 60,
		"mechanics": ["anti_gravity", "gravity_flip", "reverse_controls"],
		"boss": "Void Walker"
	},
	{
		"id": 6,
		"name": "Magma Core",
		"vibe": "Lava and pressure",
		"biome": "VOLCANIC_CORE",
		"level_start": 61,
		"level_end": 72,
		"mechanics": ["lava_kill", "rising_platforms", "fire_spiders"],
		"boss": "Magma Worm"
	},
	{
		"id": 7,
		"name": "Clockwork City",
		"vibe": "Precise time-driven machinery",
		"biome": "ENERGY_GRID",
		"level_start": 73,
		"level_end": 84,
		"mechanics": ["timed_walls", "teleporters", "rewind"],
		"boss": "Chrono Keeper"
	},
	{
		"id": 8,
		"name": "Dreamshade",
		"vibe": "Mirrors and illusions",
		"biome": "AQUA_DEPTHS",
		"level_start": 85,
		"level_end": 96,
		"mechanics": ["illusion_paths", "fake_hoops", "mirror_dimension"],
		"boss": "Reflection"
	},
	{
		"id": 9,
		"name": "The Core",
		"vibe": "Final all-systems gauntlet",
		"biome": "VOLCANIC_CORE",
		"level_start": 97,
		"level_end": 100,
		"mechanics": ["all_combined", "no_checkpoints", "precision_only"],
		"boss": "The Red King"
	}
]

var levels: Dictionary = {}


func _ready() -> void:
	if levels.is_empty():
		_generate_levels()


func get_total_levels() -> int:
	return TOTAL_LEVELS


func get_worlds() -> Array:
	return WORLD_DEFS.duplicate(true)


func get_world(world_id: int) -> Dictionary:
	for world in WORLD_DEFS:
		if int(world["id"]) == world_id:
			return world.duplicate(true)
	return {}


func get_level(level_id: int) -> Dictionary:
	if levels.is_empty():
		_generate_levels()
	var clamped := clampi(level_id, 1, TOTAL_LEVELS)
	if not levels.has(clamped):
		return {}
	return levels[clamped].duplicate(true)


func get_levels_for_world(world_id: int) -> Array:
	if levels.is_empty():
		_generate_levels()
	var world_levels: Array = []
	for level_id in range(1, TOTAL_LEVELS + 1):
		var level: Dictionary = levels[level_id]
		if int(level["world_id"]) == world_id:
			world_levels.append(level.duplicate(true))
	return world_levels


func get_next_level(level_id: int) -> int:
	return clampi(level_id + 1, 1, TOTAL_LEVELS)


func get_world_for_level(level_id: int) -> Dictionary:
	for world in WORLD_DEFS:
		if level_id >= int(world["level_start"]) and level_id <= int(world["level_end"]):
			return world.duplicate(true)
	return WORLD_DEFS[0].duplicate(true)


func _generate_levels() -> void:
	levels.clear()
	for world in WORLD_DEFS:
		var world_id := int(world["id"])
		var start_level := int(world["level_start"])
		var end_level := int(world["level_end"])
		for level_id in range(start_level, end_level + 1):
			var tier := _difficulty_for_level(level_id)
			var rng := RandomNumberGenerator.new()
			rng.seed = int((world_id * 100_003) + (level_id * 9_173))
			levels[level_id] = _build_level_data(level_id, world, tier, rng)


func _build_level_data(level_id: int, world: Dictionary, tier: String, rng: RandomNumberGenerator) -> Dictionary:
	var world_id := int(world["id"])
	var checkpoint_spacing := _checkpoint_seconds_for_tier(tier)
	var layout := _generate_layout(level_id, world_id, tier, rng)
	return {
		"id": level_id,
		"name": "Level %03d" % level_id,
		"world_id": world_id,
		"world_name": str(world["name"]),
		"biome": str(world["biome"]),
		"tier": tier,
		"par_time": _par_time_for_tier(tier) + (float(level_id % 5) * 0.35),
		"hoop_target": _hoop_target_for_tier(tier),
		"checkpoint_interval_seconds": checkpoint_spacing,
		"allowed_cores": _core_unlock_set(level_id),
		"hazard_pool": _hazards_for_level(level_id, world_id),
		"layout": layout,
		"missions": _build_missions(level_id, world_id, tier),
		"secret_exit": _has_secret_exit(level_id, world),
		"challenge_level_unlock": _has_secret_exit(level_id, world),
		"nostalgia_unlock": level_id == int(world["level_end"])
	}


func _generate_layout(level_id: int, world_id: int, tier: String, rng: RandomNumberGenerator) -> Dictionary:
	var base_y := 600.0 - (float(world_id) * 12.0)
	var entry_x := 120.0
	var cursor_x := 340.0
	var current_y := base_y
	var difficulty_scale := _difficulty_scale(tier)
	var hazards: Array = []
	var platforms: Array = []
	var hoops: Array = []
	var powerups: Array = []
	var enemies: Array = []
	var checkpoints: Array = []
	var hazard_pool: Array = _hazards_for_level(level_id, world_id)

	platforms.append({
		"kind": "static",
		"section": "entry",
		"pos": Vector2(entry_x, base_y + 10.0),
		"size": Vector2(330.0, 40.0)
	})
	hoops.append({"pos": Vector2(entry_x + 20.0, base_y - 86.0)})

	var section_defs := [
		{"name": "challenge_a", "steps": 4, "risk": 0.20},
		{"name": "challenge_b", "steps": 5, "risk": 0.28},
		{"name": "challenge_c", "steps": 5, "risk": 0.34},
		{"name": "rest", "steps": 2, "risk": 0.08},
		{"name": "challenge_d", "steps": 6, "risk": 0.40},
		{"name": "final_gauntlet", "steps": 7 + int(difficulty_scale * 2.0), "risk": 0.52}
	]

	for section in section_defs:
		var step_count := int(section["steps"])
		var section_name := str(section["name"])
		var risk := float(section["risk"]) + (difficulty_scale * 0.06)
		for _i in range(step_count):
			var gap := rng.randf_range(105.0, 190.0) + (difficulty_scale * 22.0)
			var width := rng.randf_range(130.0, 240.0)
			var y_delta := rng.randf_range(-100.0, 80.0)
			current_y = clampf(current_y + y_delta, 220.0, 640.0)
			cursor_x += gap

			var platform_kind := "static"
			if "moving_platforms" in hazard_pool and rng.randf() < 0.26:
				platform_kind = "moving"
			if "collapsing_floor" in hazard_pool and rng.randf() < 0.14:
				platform_kind = "collapsing"

			var platform_data := {
				"kind": platform_kind,
				"section": section_name,
				"pos": Vector2(cursor_x, current_y),
				"size": Vector2(width, 30.0),
				"move_axis": "x" if rng.randi() % 2 == 0 else "y",
				"move_distance": rng.randf_range(48.0, 150.0),
				"move_speed": rng.randf_range(0.75, 1.8)
			}
			platforms.append(platform_data)

			var hoop_count := 1
			if rng.randf() < 0.35:
				hoop_count += 1
			for hoop_idx in range(hoop_count):
				var offset := -22.0 + (float(hoop_idx) * 44.0)
				hoops.append({"pos": Vector2(cursor_x + offset, current_y - rng.randf_range(70.0, 130.0))})

			if rng.randf() < risk:
				_append_hazard(hazards, hazard_pool, cursor_x, current_y, width, rng, world_id)
			if rng.randf() < 0.18 + (difficulty_scale * 0.04):
				_append_enemy(enemies, level_id, cursor_x, current_y, width, rng)
			if rng.randf() < 0.10:
				_append_powerup(powerups, level_id, cursor_x, current_y, rng)

	var checkpoint_spacing := 980.0
	if tier == "basic":
		checkpoint_spacing = 900.0
	elif tier == "hazard_intro":
		checkpoint_spacing = 1050.0
	elif tier == "mechanic_combo":
		checkpoint_spacing = 1150.0
	elif tier == "mastery":
		checkpoint_spacing = 1300.0
	var checkpoint_x := checkpoint_spacing
	var end_x := cursor_x + 260.0
	while checkpoint_x < end_x - 340.0:
		checkpoints.append(Vector2(checkpoint_x, _platform_height_at_x(platforms, checkpoint_x, base_y) - 42.0))
		checkpoint_x += checkpoint_spacing

	var exit_pos := Vector2(end_x, _platform_height_at_x(platforms, end_x - 90.0, current_y) - 60.0)
	platforms.append({
		"kind": "static",
		"section": "exit",
		"pos": Vector2(end_x - 70.0, exit_pos.y + 48.0),
		"size": Vector2(220.0, 30.0)
	})

	return {
		"spawn": Vector2(110.0, base_y - 95.0),
		"exit": exit_pos,
		"track_length": end_x + 220.0,
		"platforms": platforms,
		"hazards": hazards,
		"enemies": enemies,
		"powerups": powerups,
		"hoops": hoops,
		"checkpoints": checkpoints
	}


func _append_hazard(hazards: Array, pool: Array, x: float, y: float, width: float, rng: RandomNumberGenerator, world_id: int) -> void:
	var hazard_type := str(pool[rng.randi_range(0, pool.size() - 1)])
	match hazard_type:
		"spikes":
			hazards.append({"type": "spikes", "pos": Vector2(x, y - 24.0), "width": width * 0.72})
		"lasers":
			hazards.append({
				"type": "laser",
				"from": Vector2(x - width * 0.45, y - 102.0),
				"to": Vector2(x + width * 0.45, y - 102.0),
				"cycle": rng.randf_range(1.2, 2.1)
			})
		"gravity_zone":
			hazards.append({
				"type": "gravity_zone",
				"rect": Rect2(Vector2(x - 96.0, y - 170.0), Vector2(190.0, 170.0)),
				"multiplier": rng.randf_range(0.48, 1.65)
			})
		"phase_wall":
			var allowed := ["water", "fire", "energy"][rng.randi_range(0, 2)]
			hazards.append({
				"type": "phase_wall",
				"rect": Rect2(Vector2(x + width * 0.35, y - 138.0), Vector2(34.0, 138.0)),
				"allowed_core": allowed
			})
		"rotating_blade":
			hazards.append({
				"type": "rotating_blade",
				"pos": Vector2(x, y - 68.0),
				"radius": rng.randf_range(28.0, 46.0),
				"speed": rng.randf_range(1.6, 3.8)
			})
		"collapsing_floor":
			hazards.append({
				"type": "collapse_trigger",
				"rect": Rect2(Vector2(x - width * 0.42, y - 38.0), Vector2(width * 0.84, 42.0))
			})
		"lava_flow":
			hazards.append({
				"type": "laser",
				"from": Vector2(x - width * 0.45, y + 18.0),
				"to": Vector2(x + width * 0.45, y + 18.0),
				"cycle": rng.randf_range(1.6, 2.5),
				"is_lava": true
			})
		"water_current":
			hazards.append({
				"type": "gravity_zone",
				"rect": Rect2(Vector2(x - 120.0, y - 170.0), Vector2(220.0, 170.0)),
				"multiplier": 0.78 if world_id == 3 else 0.66
			})


func _append_enemy(enemies: Array, level_id: int, x: float, y: float, width: float, rng: RandomNumberGenerator) -> void:
	if level_id > 28 and rng.randf() < 0.42:
		enemies.append({
			"type": "chaser",
			"pos": Vector2(x, y - 90.0),
			"speed": rng.randf_range(150.0, 230.0)
		})
		return
	enemies.append({
		"type": "spider",
		"from": Vector2(x - width * 0.4, y - 28.0),
		"to": Vector2(x + width * 0.4, y - 28.0),
		"speed": rng.randf_range(75.0, 145.0)
	})


func _append_powerup(powerups: Array, level_id: int, x: float, y: float, rng: RandomNumberGenerator) -> void:
	var pool := ["speed"]
	if level_id >= 25:
		pool.append_array(["enlarge", "shrink"])
	if level_id >= 49:
		pool.append("anti_gravity")
	if level_id >= 73:
		pool.append("rewind_charge")
	var kind := str(pool[rng.randi_range(0, pool.size() - 1)])
	powerups.append({
		"type": kind,
		"pos": Vector2(x + rng.randf_range(-28.0, 28.0), y - 95.0),
		"duration": 4.0 + rng.randf_range(0.0, 2.8)
	})


func _platform_height_at_x(platforms: Array, query_x: float, fallback: float) -> float:
	var nearest_dist := INF
	var nearest_y := fallback
	for p in platforms:
		var pos: Vector2 = p["pos"]
		var d := absf(pos.x - query_x)
		if d < nearest_dist:
			nearest_dist = d
			nearest_y = pos.y
	return nearest_y


func _difficulty_for_level(level_id: int) -> String:
	if level_id <= 10:
		return "basic"
	if level_id <= 30:
		return "hazard_intro"
	if level_id <= 60:
		return "mechanic_combo"
	return "mastery"


func _difficulty_scale(tier: String) -> float:
	match tier:
		"basic":
			return 0.4
		"hazard_intro":
			return 0.7
		"mechanic_combo":
			return 1.0
		"mastery":
			return 1.25
	return 0.8


func _par_time_for_tier(tier: String) -> float:
	match tier:
		"basic":
			return 11.0
		"hazard_intro":
			return 16.0
		"mechanic_combo":
			return 22.0
		"mastery":
			return 29.0
	return 18.0


func _hoop_target_for_tier(tier: String) -> int:
	match tier:
		"basic":
			return 10
		"hazard_intro":
			return 18
		"mechanic_combo":
			return 27
		"mastery":
			return 34
	return 14


func _checkpoint_seconds_for_tier(tier: String) -> float:
	match tier:
		"basic":
			return 45.0
		"hazard_intro":
			return 38.0
		"mechanic_combo":
			return 35.0
		"mastery":
			return 32.0
	return 40.0


func _core_unlock_set(level_id: int) -> Array:
	if level_id < 10:
		return ["water"]
	if level_id < 25:
		return ["water", "fire"]
	if level_id < 60:
		return ["water", "fire", "energy"]
	if level_id < 80:
		return ["fire", "energy"]
	return ["water", "fire", "energy"]


func _hazards_for_level(level_id: int, world_id: int) -> Array:
	var hazards := ["spikes", "moving_platforms"]
	if level_id >= 10:
		hazards.append("lasers")
	if level_id >= 20:
		hazards.append("gravity_zone")
	if level_id >= 30:
		hazards.append("phase_wall")
	if level_id >= 45:
		hazards.append("rotating_blade")
	if level_id >= 58:
		hazards.append("collapsing_floor")
	if world_id in [3, 8]:
		hazards.append("water_current")
	if world_id in [6, 9]:
		hazards.append("lava_flow")
	return hazards


func _has_secret_exit(level_id: int, world: Dictionary) -> bool:
	var start_level := int(world["level_start"])
	var end_level := int(world["level_end"])
	var secret_a := start_level + maxi(1, int((end_level - start_level) * 0.45))
	var secret_b := end_level - 1
	return level_id == secret_a or level_id == secret_b


func _build_missions(level_id: int, world_id: int, tier: String) -> Array:
	var missions := [
		{"id": "complete", "description": "Reach the exit core.", "goal": 1},
		{"id": "collect_hoops", "description": "Collect all target hoops.", "goal": _hoop_target_for_tier(tier)}
	]
	if level_id >= 12:
		missions.append({"id": "no_death", "description": "Finish without dying.", "goal": 1})
	if level_id >= 30:
		missions.append({"id": "time_attack", "description": "Beat the par time.", "goal": _par_time_for_tier(tier)})
	if level_id >= 45:
		missions.append({"id": "combo_chain", "description": "Reach combo streak of 8.", "goal": 8})
	if world_id >= 7:
		missions.append({"id": "mastery", "description": "No checkpoint clears x2.", "goal": 2})
	return missions
