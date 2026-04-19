extends CanvasLayer
class_name GameHUD

signal restart_requested
signal menu_requested
signal next_level_requested
signal watch_continue_requested

@onready var level_label: Label = $Margin/VBox/TopRow/LevelLabel
@onready var world_label: Label = $Margin/VBox/TopRow/WorldLabel
@onready var core_label: Label = $Margin/VBox/TopRow/CoreLabel
@onready var timer_label: Label = $Margin/VBox/TopRow/TimerLabel
@onready var hoops_label: Label = $Margin/VBox/TopRow/HoopsLabel
@onready var combo_label: Label = $Margin/VBox/TopRow/ComboLabel
@onready var streak_bar: ProgressBar = $Margin/VBox/TopRow/StreakBar
@onready var status_panel: PanelContainer = $Margin/VBox/StatusPanel
@onready var status_label: Label = $Margin/VBox/StatusPanel/StatusLabel
@onready var mission_box: VBoxContainer = $Margin/VBox/MissionBox
@onready var death_flash: ColorRect = $DeathFlash
@onready var music_pulse: ColorRect = $MusicPulse
@onready var perfect_flash: ColorRect = $PerfectFlash
@onready var near_death_flash: ColorRect = $NearDeathFlash
@onready var continue_button: Button = $Margin/VBox/BottomRow/ContinueButton
@onready var restart_button: Button = $Margin/VBox/BottomRow/RestartButton
@onready var menu_button: Button = $Margin/VBox/BottomRow/MenuButton
@onready var next_button: Button = $Margin/VBox/BottomRow/NextButton

var run_time := 0.0
var par_time := 20.0
var hoop_count := 0
var hoop_target := 0
var combo := 0
var level_id := 1
var world_name := ""
var core_name := "water"
var mission_data: Array = []
var status_timer := 0.0
var flash_timer := 0.0
var pulse_t := 0.0
var run_active := false
var perfect_timer := 0.0
var near_death_timer := 0.0


func _ready() -> void:
	continue_button.pressed.connect(func() -> void: watch_continue_requested.emit())
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	menu_button.pressed.connect(func() -> void: menu_requested.emit())
	next_button.pressed.connect(func() -> void: next_level_requested.emit())
	_set_run_active(true)
	_set_status("Ready", Color(0.40, 0.95, 1.0, 0.85))
	death_flash.modulate.a = 0.0
	music_pulse.modulate.a = 0.0
	perfect_flash.modulate.a = 0.0
	near_death_flash.modulate.a = 0.0
	continue_button.visible = false
	next_button.visible = false


func set_level_info(id: int, world: String, core: String, hoops_required: int, missions: Array) -> void:
	level_id = id
	world_name = world
	core_name = core
	hoop_target = hoops_required
	mission_data = missions.duplicate(true)
	run_time = 0.0
	_refresh_text()
	_refresh_missions()


func set_core(core: String) -> void:
	core_name = core
	_refresh_text()


func set_hoops(count: int, target: int) -> void:
	hoop_count = count
	hoop_target = target
	_refresh_text()


func set_time(value: float, par: float) -> void:
	run_time = value
	par_time = par
	_refresh_text()


func set_combo(value: int) -> void:
	combo = max(value, 0)
	streak_bar.value = clampf(float(combo) / 20.0 * 100.0, 0.0, 100.0)
	_refresh_text()


func set_status_message(message: String, tint: Color = Color(0.95, 0.95, 1.0, 0.9), duration: float = 1.6) -> void:
	_set_status(message, tint)
	status_timer = duration


func show_level_intro(level_data: Dictionary) -> void:
	var lvl := int(level_data.get("id", level_id))
	var world := str(level_data.get("world_name", world_name))
	set_status_message("WORLD %d • %s" % [int(level_data.get("world_id", 1)), world], Color(0.45, 0.90, 1.0, 0.95), 1.6)
	level_label.text = "LEVEL %03d" % lvl
	continue_button.visible = false
	next_button.visible = false


func show_death_feedback(reason: String, death_count: int) -> void:
	_set_run_active(false)
	set_status_message("Core collapsed (%s) • Deaths %d" % [reason, death_count], Color(1.0, 0.35, 0.35, 0.95), 2.0)
	continue_button.visible = true
	next_button.visible = false
	restart_button.visible = true
	flash_timer = 0.26
	death_flash.modulate = Color(1.0, 0.14, 0.14, 0.65)


func show_victory(result: Dictionary, level_data: Dictionary) -> void:
	_set_run_active(false)
	var clear_time := float(result.get("time", 0.0))
	var par := float(level_data.get("par_time", par_time))
	var best_time := clear_time <= par
	var unlocked_next := GameState.is_level_unlocked(int(level_data.get("id", 1)) + 1)
	var note := "LEVEL CLEARED • %.2fs" % clear_time
	if best_time:
		note += " • PAR BEAT"
	set_status_message(note, Color(0.45, 1.0, 0.72, 0.95), 3.0)
	continue_button.visible = false
	next_button.visible = unlocked_next
	restart_button.visible = true


func flash_perfect() -> void:
	perfect_timer = 0.22
	perfect_flash.modulate = Color(0.75, 1.0, 0.62, 0.48)
	set_status_message("Perfect landing!", Color(0.72, 1.0, 0.72, 0.95), 0.8)


func show_near_death() -> void:
	near_death_timer = 0.18
	near_death_flash.modulate = Color(1.0, 1.0, 1.0, 0.35)


func set_mission_lines(lines: Array[String]) -> void:
	for child in mission_box.get_children():
		child.queue_free()
	for line in lines:
		var label := Label.new()
		label.text = "• %s" % line
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.modulate = Color(0.80, 0.88, 1.0, 0.9)
		label.add_theme_font_size_override("font_size", 15)
		mission_box.add_child(label)


func set_run_state(active: bool) -> void:
	_set_run_active(active)


func trigger_music_pulse() -> void:
	pulse_t = 0.18
	music_pulse.modulate = Color(0.55, 0.35, 1.0, 0.16)


func _process(delta: float) -> void:
	_refresh_text()

	if status_timer > 0.0:
		status_timer = maxf(0.0, status_timer - delta)
		if status_timer <= 0.0:
			_set_status("", Color(1, 1, 1, 0.0))

	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - delta)
		death_flash.modulate.a = flash_timer * 2.0

	if pulse_t > 0.0:
		pulse_t = maxf(0.0, pulse_t - delta)
		music_pulse.modulate.a = pulse_t * 0.9

	if perfect_timer > 0.0:
		perfect_timer = maxf(0.0, perfect_timer - delta)
		perfect_flash.modulate.a = perfect_timer * 1.8

	if near_death_timer > 0.0:
		near_death_timer = maxf(0.0, near_death_timer - delta)
		near_death_flash.modulate.a = near_death_timer * 1.8


func _set_status(message: String, tint: Color) -> void:
	status_label.text = message
	status_label.modulate = tint
	status_panel.visible = message != ""


func _refresh_text() -> void:
	level_label.text = "LEVEL %03d" % level_id
	world_label.text = world_name
	core_label.text = "CORE: %s" % core_name.to_upper()
	var delta_to_par := run_time - par_time
	var sign := "+"
	if delta_to_par < 0.0:
		sign = "-"
	timer_label.text = "%.2fs (%s%.2f)" % [run_time, sign, absf(delta_to_par)]
	hoops_label.text = "HOOPS: %d / %d" % [hoop_count, hoop_target]
	combo_label.text = "COMBO x%d" % combo


func _refresh_missions() -> void:
	for child in mission_box.get_children():
		child.queue_free()
	for mission in mission_data:
		var label := Label.new()
		label.text = "• %s" % str(mission.get("description", "Objective"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.modulate = Color(0.80, 0.88, 1.0, 0.9)
		label.add_theme_font_size_override("font_size", 16)
		mission_box.add_child(label)


func _set_run_active(active: bool) -> void:
	run_active = active
	if active:
		continue_button.visible = false
		next_button.visible = false
		restart_button.visible = true
