extends CharacterBody2D
class_name ChaserEnemy

@export var speed: float = 180.0
@export var acceleration: float = 550.0
@export var search_radius: float = 900.0

var target: PlayerCore
var base_position := Vector2.ZERO
var pulse_t := 0.0

@onready var body_mesh: Polygon2D = $Body
@onready var aura: PointLight2D = $Aura
@onready var hitbox: Area2D = $Hitbox


func _ready() -> void:
	base_position = global_position
	hitbox.body_entered.connect(_on_body_entered)
	_build_shape()


func _physics_process(delta: float) -> void:
	pulse_t += delta
	aura.energy = 0.85 + sin(pulse_t * 5.0) * 0.18
	if target == null or not is_instance_valid(target):
		velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)
		move_and_slide()
		return
	var to_player := target.global_position - global_position
	if to_player.length() > search_radius:
		velocity = velocity.move_toward((base_position - global_position).normalized() * (speed * 0.4), acceleration * delta)
	else:
		velocity = velocity.move_toward(to_player.normalized() * speed, acceleration * delta)
	move_and_slide()


func set_target(player: PlayerCore) -> void:
	target = player


func _on_body_entered(body: Node) -> void:
	if body is PlayerCore:
		(body as PlayerCore).kill("enemy_chaser")


func _build_shape() -> void:
	var polygon := PackedVector2Array()
	for i in range(12):
		var a := (TAU / 12.0) * float(i)
		var r := 20.0 + sin(a * 3.0) * 4.0
		polygon.append(Vector2.RIGHT.rotated(a) * r)
	body_mesh.polygon = polygon
	body_mesh.color = Color(1.0, 0.30, 0.26, 0.92)
