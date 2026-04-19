extends Area2D
class_name ExitGate

@onready var ring: Polygon2D = $Ring
@onready var glow: PointLight2D = $Glow

var pulse_t := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	pulse_t += delta * 2.2
	var pulse := 1.0 + sin(pulse_t) * 0.08
	scale = Vector2.ONE * pulse
	glow.energy = 1.3 + absf(sin(pulse_t * 0.9)) * 0.8


func on_player_collision(player: Node) -> void:
	if player.has_method("trigger_exit"):
		player.call("trigger_exit")


func _on_body_entered(body: Node) -> void:
	on_player_collision(body)
