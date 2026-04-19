extends Area2D
class_name Checkpoint

@onready var glow: PointLight2D = $Glow
@onready var icon: Polygon2D = $Icon

var activated := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_update_visual()


func on_player_collision(player: Node) -> void:
	if activated:
		return
	_on_body_entered(player)


func _on_body_entered(body: Node) -> void:
	if activated:
		return
	if body is PlayerCore:
		activated = true
		(body as PlayerCore).set_checkpoint(global_position + Vector2(0.0, -26.0))
		_update_visual()


func _update_visual() -> void:
	if activated:
		glow.energy = 1.5
		icon.color = Color(1.0, 1.0, 0.4, 0.95)
	else:
		glow.energy = 0.9
		icon.color = Color(0.72, 0.72, 0.9, 0.85)
