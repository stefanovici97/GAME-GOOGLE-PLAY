extends Control
class_name SkinsMenu

@onready var coins_label: Label = $Panel/VBox/Header/Coins
@onready var list: ItemList = $Panel/VBox/SkinsList
@onready var details: Label = $Panel/VBox/Details
@onready var equip_button: Button = $Panel/VBox/Actions/EquipButton
@onready var buy_button: Button = $Panel/VBox/Actions/BuyButton
@onready var back_button: Button = $Panel/VBox/Actions/BackButton

var skins: Array = []
var selected_skin_id := ""


func _ready() -> void:
	equip_button.pressed.connect(_on_equip_pressed)
	buy_button.pressed.connect(_on_buy_pressed)
	back_button.pressed.connect(_on_back_pressed)
	list.item_selected.connect(_on_item_selected)
	_load_skins()
	_refresh_currency()


func _load_skins() -> void:
	skins = GameState.get_skin_catalog()
	list.clear()
	for skin in skins:
		var id := str(skin.get("id", "unknown"))
		var name := str(skin.get("name", id))
		var price := int(skin.get("price", 0))
		var owned := GameState.has_skin(id)
		var suffix := "OWNED" if owned else ("%d coins" % price)
		list.add_item("%s • %s" % [name, suffix])

	if skins.size() > 0:
		list.select(0)
		_on_item_selected(0)


func _refresh_currency() -> void:
	coins_label.text = "Coins: %d" % int(GameState.save_data.get("coins", 0))


func _on_item_selected(index: int) -> void:
	if index < 0 or index >= skins.size():
		return
	var skin: Dictionary = skins[index]
	selected_skin_id = str(skin.get("id", ""))
	var core := str(skin.get("core", "water"))
	var price := int(skin.get("price", 0))
	var unlock_level := int(skin.get("unlock_level", 1))
	var owned := GameState.has_skin(selected_skin_id)
	var is_equipped := GameState.get_selected_skin() == selected_skin_id
	details.text = "Skin: %s\nCore: %s\nUnlock: Level %d\nPrice: %d coins\nStatus: %s" % [
		str(skin.get("name", selected_skin_id)),
		core.to_upper(),
		unlock_level,
		price,
		"EQUIPPED" if is_equipped else ("OWNED" if owned else "LOCKED")
	]
	equip_button.disabled = not owned or is_equipped
	buy_button.disabled = owned or price <= 0


func _on_equip_pressed() -> void:
	if selected_skin_id == "":
		return
	if GameState.equip_skin(selected_skin_id):
		_on_item_selected(list.get_selected_items()[0] if list.get_selected_items().size() > 0 else 0)


func _on_buy_pressed() -> void:
	if selected_skin_id == "":
		return
	if GameState.buy_skin_with_coins(selected_skin_id):
		_refresh_currency()
		_load_skins()
	else:
		details.text += "\nNot enough coins."


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")
