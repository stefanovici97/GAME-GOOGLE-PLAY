extends Node2D
class_name LaserBeam

@export var beam_from := Vector2(-120.0, 0.0)
@export var beam_to := Vector2(120.0, 0.0)
@export var cycle_time := 1.6
@export var warning_ratio := 0.42
@export var damage_enabled := true

@onready var warning_line: Line2D = $WarningLine
@onready var beam_line: Line2D = $BeamLine
@onready var area: Area2D = $DamageArea
@onready var shape: CollisionShape2D = $DamageArea/CollisionShape2D

var timer := 0.0
var active := false


func _ready() -> void:
	warning_line.points = PackedVector2Array([beam_from, beam_to])
	beam_line.points = PackedVector2Array([beam_from, beam_to])
	area.body_entered.connect(_on_body_entered)
	_sync_collision_shape()
	_set_active(false)


func _process(delta: float) -> void:
	timer += delta
	var phase := fposmod(timer, maxf(cycle_time, 0.2))
	var warning_window := cycle_time * warning_ratio
	if phase < warning_window:
		var flicker := 0.4 + absf(sin(phase * 28.0)) * 0.6
		warning_line.modulate.a = flicker
		beam_line.modulate.a = 0.08
		_set_active(false)
	else:
		warning_line.modulate.a = 0.06
		beam_line.modulate.a = 0.9 + absf(sin(phase * 24.0)) * 0.1
		_set_active(damage_enabled)


func on_player_collision(player) -> void:
	if active and damage_enabled and player.has_method("kill"):
		player.kill("laser")


func _set_active(enabled: bool) -> void:
	active = enabled
	area.monitoring = enabled
	area.monitorable = enabled


func _sync_collision_shape() -> void:
	var diff := beam_to - beam_from
	var length := diff.length()
	var angle := diff.angle()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(length, 12.0)
	shape.shape = rect
	shape.position = beam_from.lerp(beam_to, 0.5)
	shape.rotation = angle


func _on_body_entered(body: Node) -> void:
	on_player_collision(body)
