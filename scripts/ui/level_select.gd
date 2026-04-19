extends Control
class_name LevelSelectUI

const LEVEL_BUTTON_SCENE := preload("res://scenes/ui/LevelButton.tscn")

@onready var title_label: Label = $Margin/VBox/TopRow/Title
@onready var world_tabs: HBoxContainer = $Margin/VBox/WorldTabs
@onready var grid: GridContainer = $Margin/VBox/WorldButtons/Grid
@onready var selection_label: Label = $Margin/VBox/BottomRow/SelectionLabel
@onready var play_button: Button = $Margin/VBox/BottomRow/PlayButton
@onready var back_button: Button = $Margin/VBox/TopRow/BackButton

var worlds: Array = []
var active_world_id := 1
var selected_level := 1


func _ready() -> void:
	worlds = LevelCatalog.get_worlds()
	selected_level = GameState.get_selected_level()
	var selected_world := LevelCatalog.get_world_for_level(selected_level)
	active_world_id = int(selected_world.get("id", 1))

	_build_world_tabs()
	_build_level_grid()
	play_button.pressed.connect(_on_play_pressed)
	back_button.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn"))


func _build_world_tabs() -> void:
	for child in world_tabs.get_children():
		child.queue_free()
	for world in worlds:
		var world_id := int(world.get("id", 1))
		var tab := Button.new()
		tab.text = "W%d" % world_id
		tab.custom_minimum_size = Vector2(74.0, 36.0)
		tab.toggle_mode = true
		tab.button_pressed = world_id == active_world_id
		tab.pressed.connect(_on_world_tab_pressed.bind(world_id))
		world_tabs.add_child(tab)


func _build_level_grid() -> void:
	for child in grid.get_children():
		child.queue_free()
	var world := LevelCatalog.get_world(active_world_id)
	if world.is_empty():
		return
	title_label.text = "LEVEL SELECT • WORLD %d %s" % [active_world_id, str(world.get("name", ""))]
	var levels := LevelCatalog.get_levels_for_world(active_world_id)
	for level_data in levels:
		var level_id := int(level_data.get("id", 1))
		var button := LEVEL_BUTTON_SCENE.instantiate()
		grid.add_child(button)
		button.setup(
			level_data,
			GameState.is_level_unlocked(level_id),
			GameState.is_level_completed(level_id),
			GameState.is_level_perfect(level_id)
		)
		button.set_selected(level_id == selected_level)
		button.pressed.connect(_on_level_button_pressed.bind(level_id))
	_update_selection_label(LevelCatalog.get_level(selected_level))
	_refresh_selection_highlight()


func _refresh_selection_highlight() -> void:
	for child in grid.get_children():
		if child is LevelButton:
			var b := child as LevelButton
			var id := int(b.level_data.get("id", -1))
			b.set_selected(id == selected_level)


func _update_selection_label(level_data: Dictionary) -> void:
	if level_data.is_empty():
		selection_label.text = "Selected: -"
		play_button.disabled = true
		return
	var level_id := int(level_data.get("id", 1))
	var unlocked := GameState.is_level_unlocked(level_id)
	selection_label.text = "Selected: L%03d • %s • %s" % [
		level_id,
		str(level_data.get("tier", "basic")).replace("_", " ").to_upper(),
		"UNLOCKED" if unlocked else "LOCKED"
	]
	play_button.disabled = not unlocked


func _on_play_pressed() -> void:
	if not GameState.is_level_unlocked(selected_level):
		return
	GameState.set_selected_level(selected_level)
	get_tree().change_scene_to_file("res://scenes/gameplay/GameScene.tscn")


func _on_world_tab_pressed(world_id: int) -> void:
	active_world_id = world_id
	_build_world_tabs()
	_build_level_grid()


func _on_level_button_pressed(level_id: int) -> void:
	selected_level = level_id
	GameState.set_selected_level(level_id)
	_update_selection_label(LevelCatalog.get_level(level_id))
	_refresh_selection_highlight()
