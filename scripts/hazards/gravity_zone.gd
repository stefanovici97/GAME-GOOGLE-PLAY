extends Area2D
class_name GravityZone

@export var gravity_multiplier: float = 1.0
@export var pulse_speed: float = 2.2

@onready var rect: CollisionShape2D = $CollisionShape2D
@onready var visual: Polygon2D = $Polygon2D

var t := 0.0


func _ready() -> void:
	_update_visual()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	t += delta
	var pulse := 0.65 + sin(t * pulse_speed) * 0.25
	visual.modulate.a = clampf(pulse, 0.35, 0.95)


func setup_zone(area_rect: Rect2, multiplier: float) -> void:
	global_position = area_rect.position + area_rect.size * 0.5
	if rect.shape is RectangleShape2D:
		(rect.shape as RectangleShape2D).size = area_rect.size
	else:
		var shape := RectangleShape2D.new()
		shape.size = area_rect.size
		rect.shape = shape
	gravity_multiplier = multiplier
	_update_visual()


func _on_body_entered(body: Node) -> void:
	if body is PlayerCore:
		(body as PlayerCore).apply_gravity_multiplier(gravity_multiplier)


func _on_body_exited(body: Node) -> void:
	if body is PlayerCore:
		(body as PlayerCore).apply_gravity_multiplier(1.0)


func _update_visual() -> void:
	var ext := Vector2.ZERO
	if rect.shape is RectangleShape2D:
		ext = (rect.shape as RectangleShape2D).size * 0.5
	var points := PackedVector2Array([
		Vector2(-ext.x, -ext.y),
		Vector2(ext.x, -ext.y),
		Vector2(ext.x, ext.y),
		Vector2(-ext.x, ext.y)
	])
	visual.polygon = points
	if gravity_multiplier < 1.0:
		visual.color = Color(0.18, 0.56, 1.0, 0.35)
	else:
		visual.color = Color(0.88, 0.26, 1.0, 0.35)
