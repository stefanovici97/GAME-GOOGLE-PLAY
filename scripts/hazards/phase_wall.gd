extends Area2D
class_name PhaseWall

@export var allowed_core: String = "water"
@export var pulse_speed: float = 3.0

@onready var body: Polygon2D = $Body
@onready var line: Polygon2D = $Edge
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var t := 0.0


func _ready() -> void:
	body.modulate = _core_color(allowed_core)
	_refresh_geometry()
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	t += delta * pulse_speed
	var a := 0.5 + sin(t) * 0.3
	body.modulate.a = a
	line.modulate.a = clampf(a + 0.25, 0.0, 1.0)


func _on_area_entered(_area: Area2D) -> void:
	# Visual-only in this prototype.
	pass


func _on_body_entered(node: Node2D) -> void:
	if node is PlayerCore:
		var p := node as PlayerCore
		if p.get_current_core() != allowed_core:
			p.kill("phase_wall")
		else:
			line.modulate = Color(1.0, 1.0, 1.0, 0.95)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_refresh_geometry()


func _refresh_geometry() -> void:
	if collision_shape == null:
		return
	if collision_shape.shape == null:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(34.0, 138.0)
		collision_shape.shape = shape
	var extents := Vector2(17.0, 69.0)
	if collision_shape.shape is RectangleShape2D:
		extents = (collision_shape.shape as RectangleShape2D).size * 0.5
	body.polygon = PackedVector2Array([
		Vector2(-extents.x, -extents.y),
		Vector2(extents.x, -extents.y),
		Vector2(extents.x, extents.y),
		Vector2(-extents.x, extents.y)
	])
	var edge_w := maxf(3.0, extents.x * 0.28)
	line.polygon = PackedVector2Array([
		Vector2(-extents.x, -extents.y),
		Vector2(-extents.x + edge_w, -extents.y),
		Vector2(-extents.x + edge_w, extents.y),
		Vector2(-extents.x, extents.y)
	])


func _core_color(core: String) -> Color:
	match core:
		"water":
			return Color(0.24, 0.86, 1.0, 0.85)
		"fire":
			return Color(1.0, 0.42, 0.18, 0.85)
		"energy":
			return Color(0.35, 1.0, 0.58, 0.85)
	return Color(0.9, 0.9, 0.95, 0.8)
