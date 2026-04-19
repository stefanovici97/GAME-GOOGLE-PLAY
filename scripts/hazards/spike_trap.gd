extends Area2D
class_name SpikeTrap

@export var pulse_speed: float = 2.4
@export var base_alpha: float = 0.55
@export var near_player_distance: float = 220.0

@onready var visual: Polygon2D = $Visual
@onready var warning_light: PointLight2D = $WarningLight

var t: float = 0.0
var player: Node2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	add_to_group("hazard")


func set_player_reference(target: Node2D) -> void:
	player = target


func _process(delta: float) -> void:
	t += delta * pulse_speed
	var pulse := 0.5 + (sin(t) * 0.5)
	var alpha := base_alpha + pulse * 0.45
	if player:
		var dist := global_position.distance_to(player.global_position)
		if dist < near_player_distance:
			alpha = minf(1.0, alpha + (1.0 - dist / near_player_distance) * 0.35)
	visual.color.a = alpha
	warning_light.energy = 0.4 + pulse * 0.55


func on_player_collision(player_core: Node) -> void:
	if player_core and player_core.has_method("kill"):
		player_core.call("kill", "spikes")


func _on_body_entered(body: Node) -> void:
	on_player_collision(body)
