extends Camera2D
class_name GameCamera

@export var follow_smoothing: float = 7.0
@export var max_offset: Vector2 = Vector2(120.0, 70.0)
@export var zoom_base: Vector2 = Vector2(1.0, 1.0)
@export var zoom_jump: Vector2 = Vector2(0.07, 0.07)

var target: Node2D
var shake_strength := 0.0
var shake_decay := 5.0
var shake_time := 0.0
var jitter := Vector2.ZERO
var desired_zoom := Vector2.ONE
var slowmo_timer := 0.0
var near_death_zoom := Vector2(0.92, 0.92)
var blur_strength := 0.0


func _ready() -> void:
	current = true
	desired_zoom = zoom_base
	zoom = zoom_base


func set_target(node: Node2D) -> void:
	target = node


func request_shake(amount: float, duration: float) -> void:
	shake_strength = maxf(shake_strength, amount)
	shake_time = maxf(shake_time, duration)


func bump_zoom(impact_speed: float) -> void:
	var n := clampf((impact_speed - 180.0) / 1200.0, 0.0, 1.0)
	desired_zoom = zoom_base - Vector2.ONE * (0.015 + n * 0.055)


func trigger_near_death_slowmo(duration: float = 0.1) -> void:
	if slowmo_timer > 0.0:
		return
	slowmo_timer = duration
	Engine.time_scale = 0.78
	desired_zoom = near_death_zoom
	blur_strength = 0.8


func _process(delta: float) -> void:
	if target:
		var lead := Vector2(target.get("velocity").x * 0.08, target.get("velocity").y * 0.04)
		lead.x = clampf(lead.x, -max_offset.x, max_offset.x)
		lead.y = clampf(lead.y, -max_offset.y, max_offset.y)
		var desired := target.global_position + lead
		global_position = global_position.lerp(desired, clampf(delta * follow_smoothing, 0.0, 1.0))

	if shake_time > 0.0:
		shake_time -= delta
		jitter = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_strength * 18.0
		shake_strength = maxf(0.0, shake_strength - delta * shake_decay)
	else:
		jitter = jitter.lerp(Vector2.ZERO, clampf(delta * 12.0, 0.0, 1.0))
	offset = jitter

	var zoom_target := desired_zoom + zoom_jump * clampf(absf(jitter.x) / 20.0, 0.0, 1.0)
	zoom = zoom.lerp(zoom_target, clampf(delta * 6.5, 0.0, 1.0))
	desired_zoom = desired_zoom.lerp(zoom_base, clampf(delta * 3.0, 0.0, 1.0))

	if slowmo_timer > 0.0:
		slowmo_timer -= delta
		if slowmo_timer <= 0.0:
			Engine.time_scale = 1.0
			desired_zoom = zoom_base
	blur_strength = maxf(0.0, blur_strength - delta * 3.0)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
