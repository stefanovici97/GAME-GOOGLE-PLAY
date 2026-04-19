extends Area2D
class_name RotatingBlade

@export var radius: float = 36.0
@export var angular_speed: float = 2.2

@onready var blade_sprite: Polygon2D = $Blade
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var hitbox_shape: CircleShape2D = collision.shape as CircleShape2D

var angle: float = 0.0


func _ready() -> void:
	if hitbox_shape != null:
		hitbox_shape.radius = radius
	_build_blade()
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func setup(pos: Vector2, data_radius: float, speed: float) -> void:
	global_position = pos
	radius = data_radius
	angular_speed = speed
	if hitbox_shape != null:
		hitbox_shape.radius = radius
	_build_blade()


func _process(delta: float) -> void:
	angle += delta * angular_speed
	rotation = angle


func _build_blade() -> void:
	if blade_sprite == null:
		return
	var points := PackedVector2Array([
		Vector2(-8.0, -radius),
		Vector2(8.0, -radius),
		Vector2(5.0, radius),
		Vector2(-5.0, radius)
	])
	blade_sprite.polygon = points


func _on_area_entered(area: Area2D) -> void:
	_try_damage(area)


func _on_body_entered(body: Node) -> void:
	_try_damage(body)


func _try_damage(target: Node) -> void:
	if target != null and target.has_method("kill"):
		target.call("kill", "rotating_blade")
