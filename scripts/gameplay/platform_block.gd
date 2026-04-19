extends AnimatableBody2D
class_name PlatformBlock

@export var platform_kind: String = "static" # static, moving, collapsing
@export var size: Vector2 = Vector2(220.0, 28.0)
@export var move_axis: String = "x"
@export var move_distance: float = 96.0
@export var move_speed: float = 1.2
@export var pulse_color := Color(0.25, 0.95, 1.0, 0.9)

var _base_position := Vector2.ZERO
var _time := 0.0
var _collapse_started := false
var _collapse_timer := 0.0
var _reactive_strength := 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_base_position = global_position
	_update_collision_shape()


func configure(data: Dictionary) -> void:
	platform_kind = str(data.get("kind", "static"))
	size = data.get("size", Vector2(220.0, 28.0))
	move_axis = str(data.get("move_axis", "x"))
	move_distance = float(data.get("move_distance", 96.0))
	move_speed = float(data.get("move_speed", 1.2))
	global_position = data.get("pos", global_position)
	_base_position = global_position
	_update_collision_shape()
	queue_redraw()


func on_player_collision(player: Node) -> void:
	_reactive_strength = 1.0
	if platform_kind == "collapsing" and not _collapse_started:
		_collapse_started = true
		_collapse_timer = 0.22
	if player.has_method("apply_gravity_multiplier"):
		# Subtle traction helper for water core when platform interaction occurs.
		player.call("apply_gravity_multiplier", 1.0)


func _physics_process(delta: float) -> void:
	_time += delta
	_reactive_strength = maxf(0.0, _reactive_strength - delta * 1.8)

	if _collapse_started:
		_collapse_timer -= delta
		if _collapse_timer <= 0.0:
			collision_layer = 0
			collision_mask = 0
			modulate.a = maxf(0.0, modulate.a - delta * 5.0)
		else:
			scale = Vector2.ONE * (1.0 + sin(_time * 80.0) * 0.02)

	if platform_kind == "moving":
		var offset := sin(_time * move_speed * TAU) * move_distance
		if move_axis == "y":
			global_position = _base_position + Vector2(0.0, offset)
		else:
			global_position = _base_position + Vector2(offset, 0.0)

	queue_redraw()


func _draw() -> void:
	var half := size * 0.5
	var base_color := Color(0.07, 0.11, 0.19, 1.0)
	var inner_rect := Rect2(-half, size)
	draw_rect(inner_rect, base_color, true)

	var pulse := 0.6 + sin(_time * 3.0) * 0.25 + _reactive_strength * 0.35
	var edge_color := pulse_color
	edge_color.a = clampf(pulse, 0.3, 1.0)
	draw_rect(inner_rect, edge_color, false, 3.0)

	if platform_kind == "collapsing":
		var warning := Color(1.0, 0.25, 0.18, 0.55 + sin(_time * 10.0) * 0.2)
		draw_line(Vector2(-half.x + 10.0, -half.y + 9.0), Vector2(half.x - 10.0, -half.y + 9.0), warning, 2.0)


func _update_collision_shape() -> void:
	if collision_shape == null:
		return
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = size
	collision_shape.shape = rect_shape
