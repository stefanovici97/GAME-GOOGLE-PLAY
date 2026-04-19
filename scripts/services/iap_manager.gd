extends Node
class_name IAPManager

signal purchase_completed(product_id: String)
signal purchase_failed(product_id: String)

const PRODUCT_REMOVE_ADS := "remove_ads_299"
const PRODUCT_ASSIST_MODE := "assist_mode"
const PRODUCT_SEASON_PASS := "season_pass_499"
const PRODUCT_LIFE_REFILL := "life_refill_099"
const PRODUCT_INFINITE_LIVES_24H := "infinite_lives_24h_199"
const PRODUCT_LEVEL_SKIP_TOKEN := "level_skip_099"
const PRODUCT_TIME_CRYSTAL_PACK := "time_crystal_pack_199"

const SKIN_PRODUCTS := {
	"golden_ball": "skin_gold_099",
	"crystal_ball": "skin_crystal_099",
	"flame_ball": "skin_flame_099",
	"galaxy_ball": "skin_galaxy_099",
	"retro_ball": "skin_retro_099"
}

func purchase(product_id: String) -> void:
	# Placeholder for Google Play Billing integration.
	if product_id == PRODUCT_REMOVE_ADS:
		GameState.has_remove_ads = true
		GameState.save_game()
		emit_signal("purchase_completed", product_id)
		return
	if product_id == PRODUCT_ASSIST_MODE:
		GameState.assist_mode_enabled = true
		GameState.save_data["settings"]["assist_mode"] = true
		GameState.save_game()
		emit_signal("purchase_completed", product_id)
		return
	if product_id == PRODUCT_SEASON_PASS:
		var season_pass: Dictionary = GameState.save_data.get("season_pass", {})
		season_pass["active"] = true
		season_pass["tier"] = max(int(season_pass.get("tier", 0)), 1)
		GameState.save_data["season_pass"] = season_pass
		GameState.save_game()
		emit_signal("purchase_completed", product_id)
		return
	if product_id == PRODUCT_LIFE_REFILL:
		var inv: Dictionary = GameState.save_data.get("utility_inventory", {})
		inv["life_refill"] = int(inv.get("life_refill", 0)) + 5
		GameState.save_data["utility_inventory"] = inv
		GameState.save_game()
		emit_signal("purchase_completed", product_id)
		return
	if product_id == PRODUCT_INFINITE_LIVES_24H:
		var inv_inf: Dictionary = GameState.save_data.get("utility_inventory", {})
		inv_inf["infinite_lives_minutes"] = int(inv_inf.get("infinite_lives_minutes", 0)) + 1440
		GameState.save_data["utility_inventory"] = inv_inf
		GameState.save_game()
		emit_signal("purchase_completed", product_id)
		return
	if product_id == PRODUCT_LEVEL_SKIP_TOKEN:
		var inv_skip: Dictionary = GameState.save_data.get("utility_inventory", {})
		inv_skip["level_skip_token"] = int(inv_skip.get("level_skip_token", 0)) + 1
		GameState.save_data["utility_inventory"] = inv_skip
		GameState.save_game()
		emit_signal("purchase_completed", product_id)
		return
	if product_id == PRODUCT_TIME_CRYSTAL_PACK:
		GameState.add_currency("time_crystals", 50)
		GameState.save_game()
		emit_signal("purchase_completed", product_id)
		return
	for skin_id in SKIN_PRODUCTS.keys():
		if SKIN_PRODUCTS[skin_id] == product_id:
			GameState.unlock_skin(skin_id)
			emit_signal("purchase_completed", product_id)
			return
	emit_signal("purchase_failed", product_id)
