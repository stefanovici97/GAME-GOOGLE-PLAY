extends Area2D
class_name CollapseTrigger

signal collapsed

@export var delay_before_drop: float = 0.18
@export var drop_duration: float = 0.85
@export var drop_distance: float = 210.0

var base_position := Vector2.ZERO
var triggered := false
var timer := 0.0
var dropping := false

@onready var visual: ColorRect = $Visual
@onready var collider: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	base_position = global_position
	visual.color = Color(1.0, 0.5, 0.1, 0.35)


func on_player_collision(player) -> void:
	if triggered:
		return
	triggered = true
	timer = delay_before_drop
	visual.color = Color(1.0, 0.28, 0.15, 0.7)


func _physics_process(delta: float) -> void:
	if not triggered:
		return
	if not dropping:
		timer -= delta
		if timer <= 0.0:
			dropping = true
			timer = drop_duration
		return
	var t := clampf(1.0 - (timer / drop_duration), 0.0, 1.0)
	global_position.y = lerpf(base_position.y, base_position.y + drop_distance, t)
	visual.modulate.a = 1.0 - t
	timer -= delta
	if timer <= 0.0:
		collider.disabled = true
		visible = false
		collapsed.emit()
