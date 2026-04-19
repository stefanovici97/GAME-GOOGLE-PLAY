extends Node2D
class_name CoreVisual

const CORE_COLORS := {
	"water": {
		"outer": Color(0.20, 0.96, 1.00, 0.95),
		"inner": Color(0.58, 0.98, 1.00, 0.90),
		"trail": Color(0.40, 0.90, 1.00, 0.80)
	},
	"fire": {
		"outer": Color(1.00, 0.45, 0.12, 0.95),
		"inner": Color(1.00, 0.86, 0.34, 0.90),
		"trail": Color(1.00, 0.62, 0.20, 0.80)
	},
	"energy": {
		"outer": Color(0.40, 1.00, 0.55, 0.95),
		"inner": Color(0.73, 1.00, 0.84, 0.90),
		"trail": Color(0.52, 1.00, 0.66, 0.85)
	}
}

@onready var blob: Polygon2D = $Blob
@onready var inner_blob: Polygon2D = $InnerBlob
@onready var trail: GPUParticles2D = $TrailParticles
@onready var impact: GPUParticles2D = $ImpactParticles
@onready var glow: PointLight2D = $Glow

var core_type: String = "water"
var pulse_time: float = 0.0
var squash_stretch: float = 1.0
var combo_streak: int = 0
var last_velocity := Vector2.ZERO
var burst_intensity := 0.0


func _ready() -> void:
	_generate_blob(blob, 34.0, 0.18, 18)
	_generate_blob(inner_blob, 24.0, 0.12, 18)
	set_core(core_type, "")
	if trail.process_material == null:
		var trail_material := ParticleProcessMaterial.new()
		trail_material.direction = Vector3(-1.0, 0.2, 0.0)
		trail_material.gravity = Vector3(0.0, 18.0, 0.0)
		trail_material.initial_velocity_min = 18.0
		trail_material.initial_velocity_max = 42.0
		trail_material.scale_min = 0.35
		trail_material.scale_max = 0.95
		trail.process_material = trail_material
	if impact.process_material == null:
		var impact_material := ParticleProcessMaterial.new()
		impact_material.spread = 180.0
		impact_material.initial_velocity_min = 60.0
		impact_material.initial_velocity_max = 130.0
		impact_material.scale_min = 0.35
		impact_material.scale_max = 0.95
		impact.process_material = impact_material
	trail.emitting = true


func set_core(new_core: String, _skin_id: String = "") -> void:
	if not CORE_COLORS.has(new_core):
		new_core = "water"
	core_type = new_core
	var palette: Dictionary = CORE_COLORS[new_core]
	blob.color = palette["outer"]
	inner_blob.color = palette["inner"]
	glow.color = palette["trail"]
	_set_particle_color(trail, palette["trail"])
	_set_particle_color(impact, palette["trail"])


func set_combo(combo: int) -> void:
	combo_streak = max(combo, 0)
	var boost := 1.0 + min(float(combo_streak), 20.0) * 0.035
	glow.energy = 1.15 * boost
	glow.texture_scale = 1.0 + min(float(combo_streak), 18.0) * 0.03
	trail.amount_ratio = clampf(0.35 + (float(combo_streak) * 0.05), 0.35, 1.0)


func set_combo_ratio(ratio: float) -> void:
	set_combo(int(clampf(ratio, 0.0, 1.0) * 20.0))


func burst_glow(amount: float) -> void:
	burst_intensity = maxf(burst_intensity, amount)
	glow.energy = maxf(glow.energy, 1.0 + amount * 2.0)


func animate_jump() -> void:
	squash_stretch = 0.78
	impact.restart()
	impact.emitting = true


func animate_land(impact_speed: float) -> void:
	var normalized := clampf((impact_speed - 180.0) / 760.0, 0.0, 1.0)
	squash_stretch = 1.0 + normalized * 0.35
	if normalized > 0.22:
		impact.restart()
		impact.emitting = true


func collapse_fx() -> void:
	scale = Vector2(0.85, 0.85)
	glow.energy = 0.4
	trail.emitting = false
	impact.restart()
	impact.emitting = true


func set_velocity_hint(v: Vector2) -> void:
	last_velocity = v


func _process(delta: float) -> void:
	pulse_time += delta * (2.1 + min(float(combo_streak), 20.0) * 0.05)
	var pulse := 1.0 + sin(pulse_time) * 0.055
	var stretch := lerpf(squash_stretch, 1.0, clampf(delta * 7.5, 0.0, 1.0))
	squash_stretch = stretch
	burst_intensity = maxf(0.0, burst_intensity - delta * 1.8)
	var speed_scale := clampf(last_velocity.length() / 760.0, 0.0, 0.22)
	var x_scale := pulse * (1.0 / stretch) + speed_scale * 0.25
	var y_scale := pulse * stretch - speed_scale * 0.16
	scale = Vector2(x_scale, y_scale)
	glow.energy = lerpf(glow.energy, 1.15 + burst_intensity * 2.0, clampf(delta * 7.0, 0.0, 1.0))

	if core_type == "energy":
		rotation = sin(pulse_time * 7.0) * 0.05
	elif core_type == "fire":
		rotation = sin(pulse_time * 3.0) * 0.02
	else:
		rotation = 0.0


func _generate_blob(target: Polygon2D, radius: float, wobble: float, points: int) -> void:
	var polygon := PackedVector2Array()
	for i in range(points):
		var a := (TAU / float(points)) * float(i)
		var r := radius * (1.0 + sin(a * 3.0 + 0.45) * wobble)
		polygon.append(Vector2(cos(a), sin(a)) * r)
	target.polygon = polygon


func _set_particle_color(node: GPUParticles2D, color: Color) -> void:
	if node.process_material == null:
		return
	var pm := node.process_material as ParticleProcessMaterial
	if pm == null:
		return
	var gradient := Gradient.new()
	var c1 := color
	c1.a = 0.85
	var c2 := color
	c2.a = 0.0
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([c1, c2])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	pm.color_ramp = ramp
