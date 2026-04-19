extends CharacterBody2D
class_name PlayerCore

signal died(reason: String)
signal reached_exit
signal hoop_collected
signal near_death_triggered
signal combo_changed(value: int)
signal core_changed(core_name: String)
signal impact(speed: float)
signal request_camera_shake(amount: float, duration: float)
signal perfect_landing

const CORE_WATER := "water"
const CORE_FIRE := "fire"
const CORE_ENERGY := "energy"

const GRAVITY := 1580.0
const BASE_JUMP := 520.0
const MAX_CHARGE_TIME := 0.65
const MAX_FALL_SPEED := 1400.0
const COYOTE_TIME := 0.09
const JUMP_BUFFER := 0.1
const NEAR_DEATH_SPEED := 980.0
const ABILITY_DOUBLE_TAP_WINDOW := 0.22

@export var start_core: String = CORE_WATER
@export var auto_cycle_core_enabled: bool = true

var current_core: String = CORE_WATER
var charge_time := 0.0
var charging := false
var jump_buffer_timer := 0.0
var coyote_timer := 0.0
var gravity_scale := 1.0
var air_control := 1.0
var move_accel := 980.0
var max_speed := 390.0
var friction := 1600.0
var jump_multiplier := 1.0
var elasticity := 0.15
var surface_stick_time := 0.0
var ability_cooldown := 0.0
var ability_cooldown_max := 1.2
var last_tap_time := -10.0
var combo := 0
var perfect_landing_window := 0.12
var perfect_landing_timer := 0.0
var last_safe_position := Vector2.ZERO
var current_checkpoint := Vector2.ZERO
var disable_input := false
var active_powerups: Dictionary = {}
var hazard_multiplier := 1.0
var pending_swipe_impulse := Vector2.ZERO
var touch_start := Vector2.ZERO
var touch_active := false
var touch_down_time := 0.0
var fast_move_timer := 0.0
var rewind_positions: Array[Vector2] = []
var rewind_max_positions := 240

@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var core_visual: Node2D = $CoreVisual
@onready var trail: GPUParticles2D = $Trail
@onready var water_fx: GPUParticles2D = $WaterFX
@onready var fire_fx: GPUParticles2D = $FireFX
@onready var energy_fx: GPUParticles2D = $EnergyFX
@onready var jump_sfx: AudioStreamPlayer2D = $SFX/Jump
@onready var impact_sfx: AudioStreamPlayer2D = $SFX/Impact
@onready var fail_sfx: AudioStreamPlayer2D = $SFX/Fail


func _ready() -> void:
	set_core(start_core, false)
	last_safe_position = global_position
	current_checkpoint = global_position
	_configure_particles()
	core_changed.emit(current_core)


func set_core(core: String, notify: bool = true) -> void:
	if core not in [CORE_WATER, CORE_FIRE, CORE_ENERGY]:
		core = CORE_WATER
	current_core = core
	_apply_core_baseline()
	_update_visual_for_core()
	if notify:
		core_changed.emit(current_core)


func _apply_core_baseline() -> void:
	match current_core:
		CORE_WATER:
			move_accel = 860.0
			max_speed = 350.0
			friction = 1450.0
			jump_multiplier = 1.02
			gravity_scale = 0.95
			air_control = 1.0
			elasticity = 0.23
		CORE_FIRE:
			move_accel = 1090.0
			max_speed = 430.0
			friction = 1050.0
			jump_multiplier = 1.18
			gravity_scale = 1.0
			air_control = 0.92
			elasticity = 0.11
		CORE_ENERGY:
			move_accel = 1200.0
			max_speed = 510.0
			friction = 760.0
			jump_multiplier = 1.0
			gravity_scale = 0.98
			air_control = 1.18
			elasticity = 0.08
	hazard_multiplier = 1.0


func respawn(at_position: Vector2) -> void:
	global_position = at_position
	velocity = Vector2.ZERO
	charge_time = 0.0
	charging = false
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	perfect_landing_timer = 0.0
	pending_swipe_impulse = Vector2.ZERO
	fast_move_timer = 0.0
	rewind_positions.clear()
	disable_input = false
	if core_visual.has_method("burst_glow"):
		core_visual.call("burst_glow", 0.22)
	trail.emitting = true


func set_checkpoint(point: Vector2) -> void:
	current_checkpoint = point
	last_safe_position = point


func apply_gravity_multiplier(multiplier: float) -> void:
	hazard_multiplier = multiplier


func apply_powerup(powerup_type: String, duration: float) -> void:
	active_powerups[powerup_type] = duration
	match powerup_type:
		"enlarge":
			scale = Vector2.ONE * 1.28
		"shrink":
			scale = Vector2.ONE * 0.74
		"speed":
			max_speed *= 1.25
			move_accel *= 1.15
		"anti_gravity":
			gravity_scale = -0.8
		"rewind_charge":
			ability_cooldown_max = 0.7


func kill(reason: String) -> void:
	if disable_input:
		return
	disable_input = true
	if core_visual.has_method("collapse_fx"):
		core_visual.call("collapse_fx")
	fail_sfx.play()
	died.emit(reason)


func force_bounce(from_point: Vector2) -> void:
	var direction := (global_position - from_point).normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.UP
	velocity = direction * 540.0
	request_camera_shake.emit(0.85, 0.22)


func trigger_exit() -> void:
	reached_exit.emit()


func collect_hoop() -> void:
	combo += 1
	GameState.set_combo(combo)
	combo_changed.emit(combo)
	hoop_collected.emit()
	if core_visual.has_method("set_combo_ratio"):
		core_visual.call("set_combo_ratio", clampf(float(combo) / 18.0, 0.0, 1.0))


func register_damage() -> void:
	combo = 0
	GameState.set_combo(combo)
	combo_changed.emit(combo)
	if core_visual.has_method("set_combo_ratio"):
		core_visual.call("set_combo_ratio", 0.0)


func _physics_process(delta: float) -> void:
	_process_timers(delta)
	_record_rewind_position()
	if disable_input:
		return
	_handle_inputs(delta)
	_apply_physics(delta)
	_process_movement(delta)
	_process_near_death(delta)
	if core_visual.has_method("set_velocity_hint"):
		core_visual.call("set_velocity_hint", velocity)


func _process_timers(delta: float) -> void:
	if jump_buffer_timer > 0.0:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)
	if coyote_timer > 0.0:
		coyote_timer = maxf(0.0, coyote_timer - delta)
	if ability_cooldown > 0.0:
		ability_cooldown = maxf(0.0, ability_cooldown - delta)
	if perfect_landing_timer > 0.0:
		perfect_landing_timer = maxf(0.0, perfect_landing_timer - delta)
	if surface_stick_time > 0.0:
		surface_stick_time = maxf(0.0, surface_stick_time - delta)
	if fast_move_timer > 0.0:
		fast_move_timer = maxf(0.0, fast_move_timer - delta)

	var expired: Array[String] = []
	for key in active_powerups.keys():
		active_powerups[key] = float(active_powerups[key]) - delta
		if float(active_powerups[key]) <= 0.0:
			expired.append(key)
	for key in expired:
		active_powerups.erase(key)
	_reset_stats_from_core_and_powerups()


func _handle_inputs(delta: float) -> void:
	var move_axis := Input.get_axis("ui_left", "ui_right")
	if Input.is_action_just_pressed("jump"):
		_detect_double_tap_ability()
		charging = true
		charge_time = 0.0
		jump_buffer_timer = JUMP_BUFFER
	if Input.is_action_pressed("jump") and charging:
		charge_time = minf(MAX_CHARGE_TIME, charge_time + delta)
	if Input.is_action_just_released("jump") and charging:
		charging = false
		_attempt_jump_release()

	if Input.is_action_just_pressed("ability"):
		_trigger_ability()
	if Input.is_action_just_pressed("core_switch") and auto_cycle_core_enabled:
		set_core(GameState.cycle_core())

	# Swipe-like controls for desktop fallback.
	if Input.is_action_just_pressed("swipe_right"):
		pending_swipe_impulse = Vector2.RIGHT * 250.0
	if Input.is_action_just_pressed("swipe_left"):
		pending_swipe_impulse = Vector2.LEFT * 250.0

	if touch_active:
		var swipe := get_viewport().get_mouse_position() - touch_start
		if swipe.length() > 18.0:
			pending_swipe_impulse = swipe.normalized() * minf(420.0, swipe.length() * 2.2)
			touch_active = false

	_apply_horizontal_input(move_axis, delta)


func _input(event: InputEvent) -> void:
	if disable_input:
		return
	if event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			touch_start = touch_event.position
			touch_active = true
			touch_down_time = Time.get_ticks_msec() / 1000.0
			charging = true
			charge_time = 0.0
			jump_buffer_timer = JUMP_BUFFER
			_detect_double_tap_ability()
		else:
			if charging:
				charging = false
				_attempt_jump_release()
			touch_active = false
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.relative.length() > 0.1:
			pending_swipe_impulse = drag.relative.normalized() * minf(390.0, drag.relative.length() * 4.5)


func _apply_horizontal_input(axis: float, delta: float) -> void:
	if absf(axis) > 0.05:
		var desired := axis * max_speed
		velocity.x = move_toward(velocity.x, desired, move_accel * air_control * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)


func _apply_physics(delta: float) -> void:
	if is_on_floor():
		coyote_timer = COYOTE_TIME
		if velocity.y > 40.0:
			emit_signal("impact", velocity.y)
			impact_sfx.pitch_scale = clampf(0.8 + (velocity.y / 1100.0), 0.8, 1.35)
			impact_sfx.play()
			var shake_strength := clampf(velocity.y / 1200.0, 0.08, 0.7)
			request_camera_shake.emit(shake_strength, 0.12)
			perfect_landing_timer = perfect_landing_window
		if current_core == CORE_WATER and absf(velocity.x) < 32.0:
			surface_stick_time = 0.06
	else:
		if surface_stick_time <= 0.0:
			velocity.y += GRAVITY * gravity_scale * hazard_multiplier * delta
	velocity.y = clampf(velocity.y, -1900.0, MAX_FALL_SPEED)

	if pending_swipe_impulse.length() > 0.01:
		velocity += pending_swipe_impulse
		fast_move_timer = 0.18
		pending_swipe_impulse = Vector2.ZERO


func _process_movement(delta: float) -> void:
	var previous_velocity := velocity
	move_and_slide()
	if is_on_floor() and perfect_landing_timer > 0.0 and absf(previous_velocity.y) > 380.0:
		perfect_landing.emit()
		combo += 1
		combo_changed.emit(combo)
		GameState.set_combo(combo)
		if core_visual.has_method("burst_glow"):
			core_visual.call("burst_glow", 0.18)

	var collision_count := get_slide_collision_count()
	for i in collision_count:
		var coll := get_slide_collision(i)
		var normal := coll.get_normal()
		if normal.y > 0.55 and previous_velocity.y > 210.0:
			velocity.y = -previous_velocity.y * elasticity
		if coll.get_collider() is Node:
			var n := coll.get_collider() as Node
			if n.has_method("on_player_collision"):
				n.call("on_player_collision", self)

	if is_on_floor():
		last_safe_position = global_position


func _process_near_death(delta: float) -> void:
	if absf(velocity.y) > NEAR_DEATH_SPEED and is_on_wall():
		near_death_triggered.emit()
	if fast_move_timer > 0.0:
		trail.amount_ratio = minf(1.0, trail.amount_ratio + delta * 8.0)
	else:
		trail.amount_ratio = maxf(0.32, trail.amount_ratio - delta * 5.0)


func _attempt_jump_release() -> void:
	if coyote_timer <= 0.0 and not is_on_floor():
		return
	var charge_ratio := clampf(charge_time / MAX_CHARGE_TIME, 0.0, 1.0)
	var jump_force := BASE_JUMP * jump_multiplier * (0.65 + charge_ratio * 0.72)
	if current_core == CORE_FIRE:
		jump_force *= 1.08
	elif current_core == CORE_WATER:
		jump_force *= 0.97
	velocity.y = -jump_force
	velocity.x += signf(velocity.x) * 40.0 * charge_ratio
	jump_sfx.pitch_scale = 0.95 + charge_ratio * 0.25
	jump_sfx.play()
	if core_visual.has_method("animate_jump"):
		core_visual.call("animate_jump")
	if core_visual.has_method("burst_glow"):
		core_visual.call("burst_glow", 0.28 + charge_ratio * 0.18)
	request_camera_shake.emit(0.18 + charge_ratio * 0.26, 0.1)


func _detect_double_tap_ability() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - last_tap_time <= ABILITY_DOUBLE_TAP_WINDOW and ability_cooldown <= 0.0:
		_trigger_ability()
	last_tap_time = now


func _trigger_ability() -> void:
	if ability_cooldown > 0.0:
		return
	ability_cooldown = ability_cooldown_max
	match current_core:
		CORE_WATER:
			velocity *= 0.72
			water_fx.emitting = false
			water_fx.restart()
			water_fx.emitting = true
			request_camera_shake.emit(0.14, 0.1)
		CORE_FIRE:
			velocity += Vector2(0.0, -250.0)
			velocity.x += signf(velocity.x + 0.01) * 240.0
			fire_fx.emitting = false
			fire_fx.restart()
			fire_fx.emitting = true
			request_camera_shake.emit(0.26, 0.14)
		CORE_ENERGY:
			velocity += Vector2.RIGHT.rotated(rotation) * 360.0
			energy_fx.emitting = false
			energy_fx.restart()
			energy_fx.emitting = true
			request_camera_shake.emit(0.22, 0.12)
	if core_visual.has_method("burst_glow"):
		core_visual.call("burst_glow", 0.42)


func _record_rewind_position() -> void:
	if rewind_positions.size() >= rewind_max_positions:
		rewind_positions.pop_front()
	rewind_positions.append(global_position)


func perform_rewind() -> void:
	if rewind_positions.size() < 15:
		return
	global_position = rewind_positions[max(0, rewind_positions.size() - 15)]
	velocity *= 0.4
	if core_visual.has_method("burst_glow"):
		core_visual.call("burst_glow", 0.5)


func _reset_stats_from_core_and_powerups() -> void:
	var previous_scale := scale
	_apply_core_baseline()
	scale = previous_scale
	if active_powerups.has("enlarge"):
		scale = Vector2.ONE * 1.28
	elif active_powerups.has("shrink"):
		scale = Vector2.ONE * 0.74
	else:
		scale = Vector2.ONE
	if active_powerups.has("speed"):
		max_speed *= 1.25
		move_accel *= 1.15
	if active_powerups.has("anti_gravity"):
		gravity_scale = -0.8
	if active_powerups.has("rewind_charge"):
		ability_cooldown_max = 0.65
	else:
		ability_cooldown_max = 1.2
	_update_visual_for_core()


func get_current_core() -> String:
	return current_core


func _configure_particles() -> void:
	water_fx.emitting = false
	fire_fx.emitting = false
	energy_fx.emitting = false
	trail.emitting = true


func _update_visual_for_core() -> void:
	if core_visual.has_method("set_core"):
		core_visual.call("set_core", current_core)
	match current_core:
		CORE_WATER:
			trail.modulate = Color(0.2, 0.95, 1.0, 0.7)
			water_fx.modulate = Color(0.45, 0.88, 1.0, 0.95)
		CORE_FIRE:
			trail.modulate = Color(1.0, 0.55, 0.2, 0.74)
			fire_fx.modulate = Color(1.0, 0.38, 0.1, 0.95)
		CORE_ENERGY:
			trail.modulate = Color(0.4, 1.0, 0.65, 0.74)
			energy_fx.modulate = Color(0.7, 1.0, 0.45, 0.95)
