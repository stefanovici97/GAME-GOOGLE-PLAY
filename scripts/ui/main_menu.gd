extends Control
class_name MainMenu

@onready var floating_core: Node2D = $CorePreview
@onready var play_button: Button = $VBox/PlayButton
@onready var levels_button: Button = $VBox/LevelsButton
@onready var skins_button: Button = $VBox/SkinsButton
@onready var settings_button: Button = $VBox/SettingsButton
@onready var title_label: Label = $VBox/Title
@onready var subtitle_label: Label = $VBox/Subtitle
@onready var daily_label: Label = $VBox/DailyLabel
@onready var currency_label: Label = $Footer/Currency
@onready var particles: CPUParticles2D = $Particles

var pulse_t := 0.0
var drift_t := 0.0
var core_base_pos := Vector2.ZERO


func _ready() -> void:
	core_base_pos = floating_core.position
	title_label.text = "BOUNCE LEGACY"
	subtitle_label.text = "Punishing. Fair. Addictive."
	if floating_core.has_method("set_core"):
		floating_core.call("set_core", GameState.get_selected_core(), GameState.get_selected_skin())
	play_button.pressed.connect(_on_play_pressed)
	levels_button.pressed.connect(_on_levels_pressed)
	skins_button.pressed.connect(_on_skins_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	_refresh_footer()
	_refresh_daily()
	_apply_focus_style()


func _process(delta: float) -> void:
	pulse_t += delta * 2.2
	drift_t += delta
	var pulse := 1.0 + sin(pulse_t) * 0.042
	floating_core.scale = Vector2.ONE * pulse
	floating_core.position = core_base_pos + Vector2(sin(drift_t * 0.9) * 10.0, cos(drift_t * 1.2) * 7.0)
	particles.speed_scale = 0.8 + absf(sin(drift_t * 0.7)) * 0.55


func _on_play_pressed() -> void:
	var target_level := max(1, GameState.get_selected_level())
	if not GameState.is_level_unlocked(target_level):
		target_level = GameState.get_highest_unlocked_level()
	GameState.set_selected_level(target_level)
	get_tree().change_scene_to_file("res://scenes/gameplay/GameScene.tscn")


func _on_levels_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/LevelSelect.tscn")


func _on_skins_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/SkinsMenu.tscn")


func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/SettingsMenu.tscn")


func _refresh_footer() -> void:
	var unlocked := GameState.get_highest_unlocked_level()
	var coins := int(GameState.save_data.get("coins", 0))
	var crystals := int(GameState.save_data.get("time_crystals", 0))
	currency_label.text = "Unlocked %d/100   •   Coins %d   •   Crystals %d" % [unlocked, coins, crystals]


func _refresh_daily() -> void:
	var challenges := GameState.get_active_daily_challenges()
	if challenges.is_empty():
		daily_label.text = "No daily challenges available."
		return
	var first: Dictionary = challenges[0]
	daily_label.text = "Daily: %s (%d/%d)" % [
		str(first.get("label", "Challenge")),
		int(first.get("progress", 0)),
		int(first.get("target", 1))
	]


func _apply_focus_style() -> void:
	for b in [play_button, levels_button, skins_button, settings_button]:
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_filter = Control.MOUSE_FILTER_STOP
