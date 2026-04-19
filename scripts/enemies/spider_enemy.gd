extends Node2D
class_name SpiderEnemy

@export var start_point: Vector2 = Vector2(-60.0, 0.0)
@export var end_point: Vector2 = Vector2(60.0, 0.0)
@export var speed: float = 90.0

@onready var body: Polygon2D = $Body
@onready var hitbox: Area2D = $Area2D

var t := 0.0
var direction := 1.0


func _ready() -> void:
	body.color = Color(1.0, 0.22, 0.36, 0.95)
	hitbox.body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	t += delta * speed / maxf(start_point.distance_to(end_point), 1.0) * direction
	if t > 1.0:
		t = 1.0
		direction = -1.0
	elif t < 0.0:
		t = 0.0
		direction = 1.0
	position = start_point.lerp(end_point, t)
	body.rotation = sin(Time.get_ticks_msec() * 0.009) * 0.08


func _on_body_entered(body_node: Node) -> void:
	if body_node.has_method("kill"):
		body_node.call("kill", "spider")
