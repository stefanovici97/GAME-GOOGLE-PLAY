extends Area2D
class_name HoopCollectible

signal collected

@onready var ring: Line2D = $Ring
@onready var pulse: PointLight2D = $Pulse
@onready var sfx: AudioStreamPlayer2D = $CollectSFX

var base_radius := 20.0
var pulse_t := 0.0
var claimed := false


func _ready() -> void:
	_configure_ring()
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	pulse_t += delta * 3.2
	var glow := 1.0 + sin(pulse_t) * 0.22
	pulse.energy = 1.0 * glow
	pulse.texture_scale = 1.0 + sin(pulse_t * 0.7) * 0.12
	modulate.a = 0.85 + sin(pulse_t) * 0.15


func on_player_collision(player: Node) -> void:
	if claimed:
		return
	claimed = true
	if player != null and player.has_method("collect_hoop"):
		player.call("collect_hoop")
	sfx.play()
	collected.emit()
	queue_free()


func _on_body_entered(body: Node) -> void:
	on_player_collision(body)


func _configure_ring() -> void:
	ring.clear_points()
	var points := 36
	for i in range(points + 1):
		var a := TAU * float(i) / float(points)
		ring.add_point(Vector2(cos(a), sin(a)) * base_radius)
