extends Button
class_name LevelButton

var level_data: Dictionary = {}
var unlocked := false
var completed := false
var perfect := false
var selected := false


func setup(data: Dictionary, is_unlocked: bool, is_completed: bool, is_perfect: bool) -> void:
	level_data = data
	unlocked = is_unlocked
	completed = is_completed
	perfect = is_perfect
	var level_id := int(level_data.get("id", 0))
	text = "%03d" % level_id
	disabled = not unlocked
	_update_visual()


func set_selected(value: bool) -> void:
	selected = value
	_update_visual()


func _update_visual() -> void:
	var base := Color(0.16, 0.22, 0.32, 0.95)
	if not unlocked:
		base = Color(0.10, 0.10, 0.14, 0.80)
	elif perfect:
		base = Color(0.60, 0.82, 1.0, 0.96)
	elif completed:
		base = Color(0.35, 0.58, 0.88, 0.95)
	if selected:
		base = base.lightened(0.2)
	modulate = base

