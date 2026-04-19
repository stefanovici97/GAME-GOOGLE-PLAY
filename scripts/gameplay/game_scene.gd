extends Node2D
class_name GameScene

const PLAYER_SCENE := preload("res://scenes/core/PlayerCore.tscn")
const PLATFORM_SCENE := preload("res://scenes/gameplay/PlatformBlock.tscn")
const SPIKE_SCENE := preload("res://scenes/hazards/SpikeTrap.tscn")
const LASER_SCENE := preload("res://scenes/hazards/LaserBeam.tscn")
const GRAVITY_SCENE := preload("res://scenes/hazards/GravityZone.tscn")
const PHASE_WALL_SCENE := preload("res://scenes/hazards/PhaseWall.tscn")
const BLADE_SCENE := preload("res://scenes/hazards/RotatingBlade.tscn")
const COLLAPSE_SCENE := preload("res://scenes/hazards/CollapseTrigger.tscn")
const EXIT_SCENE := preload("res://scenes/hazards/ExitGate.tscn")
const HOOP_SCENE := preload("res://scenes/gameplay/HoopCollectible.tscn")
const CHECKPOINT_SCENE := preload("res://scenes/gameplay/Checkpoint.tscn")
const POWERUP_SCENE := preload("res://scenes/gameplay/PowerupPickup.tscn")
const SPIDER_SCENE := preload("res://scenes/enemies/SpiderEnemy.tscn")
const CHASER_SCENE := preload("res://scenes/enemies/ChaserEnemy.tscn")

@onready var world_root: Node2D = $WorldRoot
@onready var gameplay_root: Node2D = $WorldRoot/GameplayRoot
@onready var foreground_root: Node2D = $WorldRoot/ForegroundRoot
@onready var player_spawn_root: Node2D = $WorldRoot/PlayerRoot
@onready var camera: GameCamera = $GameCamera
@onready var hud_ui: GameHUD = $HUD
@onready var environment: ReactiveBackground = $WorldRoot/ReactiveBackground
@onready var death_timer: Timer = $DeathTimer
@onready var restart_fade: ColorRect = $RestartFlash
@onready var audio_music: AudioStreamPlayer = $Music
@onready var near_death_timer: Timer = $NearDeathTimer

var level_data: Dictionary = {}
var current_level_id: int = 1
var player: PlayerCore
var hoop_total: int = 0
var hoop_collected: int = 0
var death_count: int = 0
var run_started: bool = false
var checkpoints: Array[Vector2] = []
var last_checkpoint := Vector2.ZERO
var level_time: float = 0.0
var level_completed := false
var active_missions: Array = []
var combo_streak: int = 0
var target_core_set: Array = []
var continue_request_pending := false


func _ready() -> void:
	death_timer.timeout.connect(_on_death_timer_timeout)
	near_death_timer.timeout.connect(_on_near_death_timeout)
	hud_ui.restart_requested.connect(_on_retry_requested)
	hud_ui.next_level_requested.connect(_on_next_level_requested)
	hud_ui.menu_requested.connect(_on_back_to_menu_requested)
	hud_ui.watch_continue_requested.connect(_on_watch_continue_requested)
	AdManager.rewarded_granted.connect(_on_rewarded_granted)
	GameState.settings_changed.connect(_apply_audio_settings)
	restart_fade.modulate.a = 0.0
	restart_fade.visible = true
	_apply_audio_settings()
	_setup_level(GameState.get_selected_level())
	_start_run()


func _process(delta: float) -> void:
	if not run_started or level_completed:
		return
	level_time += delta
	hud_ui.set_time(level_time, float(level_data.get("par_time", 20.0)))
	hud_ui.set_combo(combo_streak)
	hud_ui.trigger_music_pulse()
	_update_mission_display()
	_update_restart_flash(delta)


func _setup_level(level_id: int) -> void:
	current_level_id = level_id
	GameState.set_selected_level(level_id)
	level_data = LevelCatalog.get_level(level_id)
	if level_data.is_empty():
		push_warning("No level data for id %d" % level_id)
		level_data = LevelCatalog.get_level(1)
	target_core_set = level_data.get("allowed_cores", ["water"])
	var start_core := _resolved_start_core()
	if GameState.get_selected_core() != start_core:
		GameState.set_selected_core(start_core)
	var track_length := float(level_data.get("layout", {}).get("track_length", 2600.0))
	environment.configure(level_data.get("biome", "NEON_VOID"), track_length, 760.0)
	_clear_spawned_nodes()
	_spawn_layout()
	_spawn_player()
	_sync_hud_meta()
	level_time = 0.0
	level_completed = false
	death_count = 0
	combo_streak = 0
	hoop_collected = 0
	run_started = true


func _start_run() -> void:
	GameState.start_run(current_level_id)
	GameState.register_session_run()
	hud_ui.show_level_intro(level_data)
	hud_ui.set_run_state(true)
	_update_mission_display()


func _clear_spawned_nodes() -> void:
	for child in gameplay_root.get_children():
		child.queue_free()
	for child in foreground_root.get_children():
		child.queue_free()
	for child in player_spawn_root.get_children():
		child.queue_free()
	checkpoints.clear()
	last_checkpoint = Vector2.ZERO


func _spawn_layout() -> void:
	var layout: Dictionary = level_data.get("layout", {})
	hoop_total = 0

	for data in layout.get("platforms", []):
		var platform := PLATFORM_SCENE.instantiate() as PlatformBlock
		gameplay_root.add_child(platform)
		platform.configure(data)

	for hazard in layout.get("hazards", []):
		_spawn_hazard(hazard)

	for hoop_data in layout.get("hoops", []):
		var hoop := HOOP_SCENE.instantiate() as HoopCollectible
		foreground_root.add_child(hoop)
		hoop.global_position = hoop_data.get("pos", Vector2.ZERO)
		hoop.collected.connect(_on_hoop_collected)
		hoop_total += 1

	for cp in layout.get("checkpoints", []):
		var checkpoint := CHECKPOINT_SCENE.instantiate() as Checkpoint
		foreground_root.add_child(checkpoint)
		checkpoint.global_position = cp
		checkpoints.append(cp)
	last_checkpoint = layout.get("spawn", Vector2.ZERO)

	for p_data in layout.get("powerups", []):
		var powerup := POWERUP_SCENE.instantiate() as PowerupPickup
		powerup.powerup_type = p_data.get("type", "speed")
		powerup.duration = float(p_data.get("duration", 4.0))
		foreground_root.add_child(powerup)
		powerup.global_position = p_data.get("pos", Vector2.ZERO)

	for e_data in layout.get("enemies", []):
		_spawn_enemy(e_data)

	var exit_gate := EXIT_SCENE.instantiate() as ExitGate
	foreground_root.add_child(exit_gate)
	exit_gate.global_position = layout.get("exit", Vector2(1800.0, 400.0))


func _spawn_hazard(hazard: Dictionary) -> void:
	var hazard_type := str(hazard.get("type", "spikes"))
	match hazard_type:
		"spikes":
			var spike := SPIKE_SCENE.instantiate() as SpikeTrap
			foreground_root.add_child(spike)
			spike.global_position = hazard.get("pos", Vector2.ZERO)
			_spike_resize(spike, float(hazard.get("width", 120.0)))
			if player:
				spike.set_player_reference(player)
		"laser":
			var laser := LASER_SCENE.instantiate() as LaserBeam
			laser.beam_from = hazard.get("from", Vector2.ZERO)
			laser.beam_to = hazard.get("to", Vector2.RIGHT * 200.0)
			laser.cycle_time = float(hazard.get("cycle", 1.8))
			laser.damage_enabled = true
			foreground_root.add_child(laser)
			laser.global_position = Vector2.ZERO
		"gravity_zone":
			var zone := GRAVITY_SCENE.instantiate() as GravityZone
			foreground_root.add_child(zone)
			var rect := hazard.get("rect", Rect2(Vector2.ZERO, Vector2(180.0, 120.0)))
			zone.setup_zone(rect, float(hazard.get("multiplier", 1.0)))
		"phase_wall":
			var wall := PHASE_WALL_SCENE.instantiate() as PhaseWall
			wall.allowed_core = hazard.get("allowed_core", "water")
			foreground_root.add_child(wall)
			var wall_rect := hazard.get("rect", Rect2(Vector2.ZERO, Vector2(40.0, 120.0)))
			wall.global_position = wall_rect.position + wall_rect.size * 0.5
			wall.scale = Vector2(maxf(0.35, wall_rect.size.x / 60.0), maxf(0.5, wall_rect.size.y / 160.0))
		"rotating_blade":
			var blade := BLADE_SCENE.instantiate() as RotatingBlade
			foreground_root.add_child(blade)
			blade.setup(
				hazard.get("pos", Vector2.ZERO),
				float(hazard.get("radius", 36.0)),
				float(hazard.get("speed", 2.2))
			)
		"collapse_trigger":
			var collapse := COLLAPSE_SCENE.instantiate() as CollapseTrigger
			foreground_root.add_child(collapse)
			var collapse_rect := hazard.get("rect", Rect2(Vector2.ZERO, Vector2(120.0, 30.0)))
			collapse.global_position = collapse_rect.position + collapse_rect.size * 0.5
			collapse.scale = Vector2(maxf(0.45, collapse_rect.size.x / 120.0), 1.0)


func _spawn_enemy(enemy_data: Dictionary) -> void:
	var enemy_type := str(enemy_data.get("type", "spider"))
	match enemy_type:
		"spider":
			var spider := SPIDER_SCENE.instantiate() as SpiderEnemy
			foreground_root.add_child(spider)
			spider.global_position = enemy_data.get("from", Vector2.ZERO)
			spider.start_point = Vector2.ZERO
			spider.end_point = enemy_data.get("to", spider.global_position) - spider.global_position
			spider.speed = float(enemy_data.get("speed", 95.0))
		"chaser":
			var chaser := CHASER_SCENE.instantiate() as ChaserEnemy
			foreground_root.add_child(chaser)
			chaser.global_position = enemy_data.get("pos", Vector2.ZERO)
			chaser.speed = float(enemy_data.get("speed", 180.0))
			if player:
				chaser.set_target(player)


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as PlayerCore
	player_spawn_root.add_child(player)
	var spawn_pos := level_data.get("layout", {}).get("spawn", Vector2(120.0, 450.0))
	player.global_position = spawn_pos
	var start_core := _resolved_start_core()
	player.start_core = start_core
	player.set_core(start_core)
	player.died.connect(_on_player_died)
	player.reached_exit.connect(_on_player_exit)
	player.hoop_collected.connect(_on_hoop_collected)
	player.near_death_triggered.connect(_on_near_death_triggered)
	player.combo_changed.connect(_on_combo_changed)
	player.impact.connect(_on_player_impact)
	player.request_camera_shake.connect(_on_camera_shake_requested)
	player.core_changed.connect(_on_player_core_changed)
	player.perfect_landing.connect(_on_perfect_landing)
	camera.set_target(player)
	environment.set_player_reference(player)
	environment.set_core_energy(player.get_current_core())
	for child in foreground_root.get_children():
		if child is SpikeTrap:
			(child as SpikeTrap).set_player_reference(player)
		elif child is ChaserEnemy:
			(child as ChaserEnemy).set_target(player)
	hud_ui.set_core(player.get_current_core())


func _resolved_start_core() -> String:
	if target_core_set.is_empty():
		return GameState.CORE_WATER
	var selected := GameState.get_selected_core()
	if selected in target_core_set:
		return selected
	return str(target_core_set[0])


func _sync_hud_meta() -> void:
	active_missions = level_data.get("missions", [])
	hud_ui.set_level_info(
		int(level_data.get("id", 1)),
		str(level_data.get("world_name", "Unknown World")),
		_resolved_start_core(),
		int(level_data.get("hoop_target", 10)),
		active_missions
	)
	hud_ui.set_hoops(0, int(level_data.get("hoop_target", 10)))


func _on_player_died(reason: String) -> void:
	if level_completed:
		return
	death_count += 1
	GameState.note_run_death()
	AdManager.register_failure()
	hud_ui.show_death_feedback(reason, death_count)
	hud_ui.set_run_state(false)
	camera.request_shake(0.45, 0.16)
	restart_fade.modulate = Color(1.0, 0.25, 0.25, 0.45)
	death_timer.start(0.35)


func _on_death_timer_timeout() -> void:
	_restart_from_checkpoint()


func _restart_from_checkpoint() -> void:
	if player == null:
		return
	var respawn_point := player.current_checkpoint if player.current_checkpoint != Vector2.ZERO else last_checkpoint
	if respawn_point == Vector2.ZERO:
		respawn_point = level_data.get("layout", {}).get("spawn", Vector2(120.0, 450.0))
	player.respawn(respawn_point)
	player.disable_input = false
	run_started = true
	level_completed = false
	hud_ui.set_run_state(true)
	restart_fade.modulate = Color(1.0, 1.0, 1.0, 0.2)


func _on_player_exit() -> void:
	if level_completed:
		return
	level_completed = true
	run_started = false
	var result := GameState.finish_run(int(level_data.get("hoop_target", 10)))
	LeaderboardService.submit_score(LeaderboardService.BOARD_GLOBAL, str(current_level_id), float(result.get("time", 0.0)))
	hud_ui.show_victory(result, level_data)
	hud_ui.set_run_state(false)
	camera.request_shake(0.22, 0.12)


func _on_hoop_collected() -> void:
	hoop_collected += 1
	GameState.note_hoop_collected()
	hud_ui.set_hoops(hoop_collected, int(level_data.get("hoop_target", 10)))


func _on_combo_changed(value: int) -> void:
	combo_streak = value
	hud_ui.set_combo(value)


func _on_player_impact(speed: float) -> void:
	camera.bump_zoom(speed)
	environment.on_player_impact(speed)


func _on_camera_shake_requested(amount: float, duration: float) -> void:
	camera.request_shake(amount, duration)


func _on_player_core_changed(core_name: String) -> void:
	hud_ui.set_core(core_name)
	environment.set_core_energy(core_name)


func _on_perfect_landing() -> void:
	hud_ui.flash_perfect()


func _on_near_death_triggered() -> void:
	if near_death_timer.time_left > 0.0:
		return
	near_death_timer.start(0.22)
	camera.trigger_near_death_slowmo(0.18)
	camera.request_shake(0.22, 0.1)
	hud_ui.show_near_death()


func _on_near_death_timeout() -> void:
	Engine.time_scale = 1.0


func _on_retry_requested() -> void:
	_setup_level(current_level_id)
	_start_run()


func _on_next_level_requested() -> void:
	var next_level := LevelCatalog.get_next_level(current_level_id)
	if not GameState.is_level_unlocked(next_level):
		next_level = GameState.get_highest_unlocked_level()
	_setup_level(next_level)
	_start_run()


func _on_back_to_menu_requested() -> void:
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")


func _on_watch_continue_requested() -> void:
	if death_timer.time_left <= 0.0 or level_completed:
		return
	if continue_request_pending:
		return
	continue_request_pending = true
	AdManager.show_rewarded(AdManager.RewardType.CONTINUE)


func _on_rewarded_granted(reward_id: String) -> void:
	if reward_id != "continue_after_death" or not continue_request_pending:
		return
	continue_request_pending = false
	death_timer.stop()
	_restart_from_checkpoint()
	hud_ui.set_status_message("Second chance granted", Color(0.42, 1.0, 0.72, 0.95), 1.6)


func _apply_audio_settings() -> void:
	if audio_music == null:
		return
	var music_volume := float(GameState.get_setting("music_volume", 0.75))
	audio_music.volume_db = linear_to_db(clampf(music_volume, 0.001, 1.0))


func _update_restart_flash(delta: float) -> void:
	if restart_fade.modulate.a > 0.01:
		var c := restart_fade.modulate
		c.a = maxf(0.0, c.a - delta * 3.6)
		restart_fade.modulate = c


func _update_mission_display() -> void:
	var lines: Array[String] = []
	for mission in active_missions:
		var mid := str(mission.get("id", ""))
		var goal := float(mission.get("goal", 1))
		var progress := _mission_progress(mid, goal)
		lines.append("%s: %d/%d" % [str(mission.get("description", mid)), int(progress), int(goal)])
	hud_ui.set_mission_lines(lines)


func _mission_progress(mission_id: String, goal: float) -> float:
	match mission_id:
		"complete":
			return 1.0 if level_completed else 0.0
		"collect_hoops":
			return minf(goal, float(hoop_collected))
		"no_death":
			return 1.0 if death_count == 0 else 0.0
		"time_attack":
			return goal if level_time <= goal else clampf(goal - (level_time - goal), 0.0, goal)
		"combo_chain":
			return minf(goal, float(combo_streak))
		"mastery":
			return 1.0 if death_count == 0 and level_time <= float(level_data.get("par_time", 20.0)) * 1.15 else 0.0
	return 0.0


func _spike_resize(spike: SpikeTrap, width: float) -> void:
	var point_count := maxi(3, int(width / 26.0))
	var polygon := PackedVector2Array()
	var half := width * 0.5
	polygon.append(Vector2(-half, 0.0))
	for i in range(point_count):
		var x := -half + (float(i) / float(point_count - 1)) * width
		var y := -26.0 if i % 2 == 0 else -10.0
		polygon.append(Vector2(x, y))
	polygon.append(Vector2(half, 0.0))
	if spike.get_node_or_null("Visual") is Polygon2D:
		(spike.get_node("Visual") as Polygon2D).polygon = polygon
	if spike.get_node_or_null("CollisionShape2D") is CollisionShape2D:
		var c := spike.get_node("CollisionShape2D") as CollisionShape2D
		if c.shape is RectangleShape2D:
			(c.shape as RectangleShape2D).size = Vector2(width, 26.0)
