extends Area2D
class_name PowerupPickup

@export var powerup_type: String = "speed"
@export var duration: float = 4.0

@onready var shape: CollisionShape2D = $CollisionShape2D
@onready var visual: Polygon2D = $Visual
@onready var glow: PointLight2D = $Glow

var pulse_t: float = 0.0


func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)
	_set_style()


func _process(delta: float) -> void:
	pulse_t += delta * 2.4
	var pulse := 0.9 + sin(pulse_t) * 0.1
	visual.scale = Vector2.ONE * pulse
	glow.energy = 0.7 + pulse * 0.8


func _on_body_entered(body: Node) -> void:
	if body == null:
		return
	if body.has_method("apply_powerup"):
		body.call("apply_powerup", powerup_type, duration)
	queue_free()


func _set_style() -> void:
	match powerup_type:
		"enlarge":
			visual.color = Color(0.50, 0.75, 1.00, 0.95)
			glow.color = Color(0.50, 0.75, 1.00, 0.95)
		"shrink":
			visual.color = Color(0.96, 0.70, 1.00, 0.95)
			glow.color = Color(0.96, 0.70, 1.00, 0.95)
		"anti_gravity":
			visual.color = Color(0.80, 1.00, 0.62, 0.95)
			glow.color = Color(0.80, 1.00, 0.62, 0.95)
		"rewind_charge":
			visual.color = Color(1.00, 0.95, 0.45, 0.95)
			glow.color = Color(1.00, 0.95, 0.45, 0.95)
		_:
			visual.color = Color(1.00, 0.52, 0.24, 0.95)
			glow.color = Color(1.00, 0.52, 0.24, 0.95)
