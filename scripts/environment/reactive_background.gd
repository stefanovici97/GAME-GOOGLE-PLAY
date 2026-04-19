extends Node2D
class_name ReactiveBackground

const BIOME_COLORS := {
	"NEON_VOID": {
		"bg_a": Color(0.03, 0.02, 0.08, 1.0),
		"bg_b": Color(0.02, 0.00, 0.12, 1.0),
		"fog": Color(0.20, 0.24, 0.55, 0.15),
		"accent": Color(0.35, 0.95, 1.0, 0.75)
	},
	"VOLCANIC_CORE": {
		"bg_a": Color(0.11, 0.03, 0.03, 1.0),
		"bg_b": Color(0.20, 0.06, 0.02, 1.0),
		"fog": Color(0.75, 0.16, 0.08, 0.18),
		"accent": Color(1.0, 0.42, 0.20, 0.75)
	},
	"AQUA_DEPTHS": {
		"bg_a": Color(0.00, 0.08, 0.15, 1.0),
		"bg_b": Color(0.00, 0.14, 0.23, 1.0),
		"fog": Color(0.18, 0.62, 0.88, 0.18),
		"accent": Color(0.30, 0.95, 1.0, 0.75)
	},
	"ENERGY_GRID": {
		"bg_a": Color(0.02, 0.06, 0.11, 1.0),
		"bg_b": Color(0.03, 0.10, 0.18, 1.0),
		"fog": Color(0.25, 0.90, 0.60, 0.15),
		"accent": Color(0.40, 1.0, 0.62, 0.75)
	}
}

const LAYER_COUNT := 3
const PARTICLE_COUNT := 140

var biome: String = "NEON_VOID"
var player: Node2D
var level_width: float = 4600.0
var world_height: float = 720.0
var t: float = 0.0
var beat_time: float = 0.0
var bpm: float = 108.0
var particles: Array = []
var wave_offsets: Array = []
var camera_offset := Vector2.ZERO
var core_accent := Color(0.35, 0.95, 1.0, 0.75)
var impact_flash := 0.0


func _ready() -> void:
	randomize()
	_generate_particles()
	wave_offsets = [randf() * TAU, randf() * TAU, randf() * TAU]
	queue_redraw()


func configure(target_biome: String, width: float, height: float = 720.0) -> void:
	biome = target_biome
	level_width = maxf(width, 1800.0)
	world_height = maxf(height, 480.0)
	_generate_particles()
	queue_redraw()


func set_player_reference(node: Node2D) -> void:
	player = node


func _process(delta: float) -> void:
	t += delta
	beat_time += delta
	if beat_time > 60.0 / bpm:
		beat_time -= 60.0 / bpm

	if player != null and is_instance_valid(player):
		camera_offset = camera_offset.lerp(player.global_position, clampf(delta * 1.8, 0.0, 1.0))

	for p in particles:
		p["pos"] += p["vel"] * delta
		if p["pos"].x > level_width + 200.0:
			p["pos"].x = -200.0
		if p["pos"].x < -220.0:
			p["pos"].x = level_width + 200.0
		if p["pos"].y > world_height + 80.0:
			p["pos"].y = -80.0
		if p["pos"].y < -120.0:
			p["pos"].y = world_height + 80.0
	impact_flash = maxf(0.0, impact_flash - delta * 2.5)
	queue_redraw()


func _draw() -> void:
	var palette: Dictionary = BIOME_COLORS.get(biome, BIOME_COLORS["NEON_VOID"])
	var bg_a: Color = palette["bg_a"]
	var bg_b: Color = palette["bg_b"]
	var fog_color: Color = palette["fog"]
	var accent: Color = core_accent.lerp(palette["accent"], 0.35)
	accent.a = maxf(accent.a, 0.65 + impact_flash * 0.2)

	_draw_gradient_background(bg_a, bg_b)
	_draw_energy_waves(fog_color)
	_draw_grid_lines(accent)
	_draw_particle_layers(accent)
	_draw_core_glow(accent)
	_draw_fog_bands(fog_color)


func set_core_energy(core_name: String) -> void:
	match core_name:
		"water":
			core_accent = Color(0.34, 0.94, 1.0, 0.75)
		"fire":
			core_accent = Color(1.0, 0.50, 0.18, 0.75)
		"energy":
			core_accent = Color(0.45, 1.0, 0.62, 0.75)
		_:
			core_accent = Color(0.35, 0.95, 1.0, 0.75)


func on_player_impact(speed: float) -> void:
	var strength := clampf((speed - 220.0) / 1200.0, 0.0, 1.0)
	impact_flash = maxf(impact_flash, strength)


func _draw_gradient_background(top: Color, bottom: Color) -> void:
	var strip_h := world_height / 16.0
	for i in range(16):
		var ratio := float(i) / 15.0
		var col := top.lerp(bottom, ratio)
		draw_rect(Rect2(Vector2(-300.0, float(i) * strip_h - 10.0), Vector2(level_width + 600.0, strip_h + 12.0)), col, true)


func _draw_energy_waves(color: Color) -> void:
	for i in range(3):
		var points := PackedVector2Array()
		var wave_h := 130.0 + float(i) * 80.0
		var amp := 26.0 + float(i) * 8.0
		var depth := 0.20 + float(i) * 0.18
		var phase := t * (0.3 + depth) + wave_offsets[i]
		var x_step := 48.0
		var x := -220.0
		while x <= level_width + 220.0:
			var y := wave_h + sin((x * 0.0035) + phase) * amp + cos((x * 0.0022) - phase * 0.6) * (amp * 0.5)
			points.append(Vector2(x, y))
			x += x_step
		if points.size() > 1:
			var c := color
			c.a *= 0.42 - (float(i) * 0.09)
			draw_polyline(points, c, 2.0, true)


func _draw_grid_lines(accent: Color) -> void:
	var parallax_shift := camera_offset.x * 0.08
	for i in range(24):
		var x := fposmod(float(i) * 240.0 - parallax_shift, level_width + 380.0) - 180.0
		var c := accent
		c.a = 0.04 + absf(sin(t * 0.5 + float(i))) * 0.03
		draw_line(Vector2(x, 0.0), Vector2(x - 60.0, world_height), c, 1.0)


func _draw_particle_layers(accent: Color) -> void:
	for p in particles:
		var depth: float = p["depth"]
		var col := accent
		col.a = (0.18 + (1.0 - depth) * 0.42) * p["alpha"]
		var radius := p["size"] * (1.0 + sin(t * p["pulse"] + p["phase"]) * 0.18)
		var x := p["pos"].x - camera_offset.x * depth * 0.24
		var y := p["pos"].y - camera_offset.y * depth * 0.10
		draw_circle(Vector2(x, y), radius, col)


func _draw_core_glow(accent: Color) -> void:
	if player == null or not is_instance_valid(player):
		return
	var beat := absf(sin((beat_time / (60.0 / bpm)) * PI))
	var radius := 170.0 + beat * 60.0
	var c := accent
	c.a = 0.14 + beat * 0.08
	draw_circle(player.global_position, radius, c)


func _draw_fog_bands(fog_color: Color) -> void:
	for i in range(LAYER_COUNT):
		var y := world_height - 160.0 + float(i) * 68.0 + sin(t * (0.18 + float(i) * 0.06) + wave_offsets[i]) * 20.0
		var alpha := 0.08 + sin(t * 0.7 + float(i)) * 0.02
		var c := fog_color
		c.a = alpha
		draw_rect(Rect2(Vector2(-220.0, y), Vector2(level_width + 440.0, 180.0)), c, true)


func _generate_particles() -> void:
	particles.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(level_width * 10.0) + biome.hash()
	for _i in range(PARTICLE_COUNT):
		var depth := rng.randf_range(0.15, 1.0)
		var base_speed := lerpf(8.0, 52.0, depth)
		particles.append({
			"pos": Vector2(rng.randf_range(-120.0, level_width + 120.0), rng.randf_range(-60.0, world_height + 40.0)),
			"vel": Vector2(rng.randf_range(-0.6, 1.0) * base_speed, rng.randf_range(-0.35, 0.35) * base_speed),
			"depth": depth,
			"size": rng.randf_range(0.8, 3.8),
			"phase": rng.randf_range(0.0, TAU),
			"pulse": rng.randf_range(0.6, 2.6),
			"alpha": rng.randf_range(0.55, 1.0)
		})
