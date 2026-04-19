extends Control
class_name SettingsMenu

@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var vibration_toggle: CheckButton = %VibrationToggle
@onready var shake_toggle: CheckButton = %ScreenShakeToggle
@onready var blur_toggle: CheckButton = %MotionBlurToggle
@onready var assist_toggle: CheckButton = %AssistToggle
@onready var back_button: Button = %BackButton
@onready var reset_button: Button = %ResetButton
@onready var title_label: Label = %Title


func _ready() -> void:
	_load_values()
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	vibration_toggle.toggled.connect(func(v: bool) -> void: _set_bool("vibration", v))
	shake_toggle.toggled.connect(func(v: bool) -> void: _set_bool("screen_shake", v))
	blur_toggle.toggled.connect(func(v: bool) -> void: _set_bool("motion_blur", v))
	assist_toggle.toggled.connect(func(v: bool) -> void: _set_bool("assist_mode", v))
	back_button.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn"))
	reset_button.pressed.connect(_on_reset_pressed)
	title_label.text = "SETTINGS"


func _load_values() -> void:
	music_slider.value = float(GameState.get_setting("music_volume", 0.75))
	sfx_slider.value = float(GameState.get_setting("sfx_volume", 0.9))
	vibration_toggle.button_pressed = bool(GameState.get_setting("vibration", true))
	shake_toggle.button_pressed = bool(GameState.get_setting("screen_shake", true))
	blur_toggle.button_pressed = bool(GameState.get_setting("motion_blur", true))
	assist_toggle.button_pressed = bool(GameState.get_setting("assist_mode", false))


func _on_music_changed(v: float) -> void:
	GameState.set_setting("music_volume", v)


func _on_sfx_changed(v: float) -> void:
	GameState.set_setting("sfx_volume", v)


func _set_bool(setting_name: String, value: bool) -> void:
	GameState.set_setting(setting_name, value)


func _on_reset_pressed() -> void:
	GameState.reset_progress()
	_load_values()
