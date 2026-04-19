extends Node

const BOARD_GLOBAL := "global_best_times"
const BOARD_DAILY := "daily_challenges"

var connected := false
var local_scores: Dictionary = {
	BOARD_GLOBAL: {},
	BOARD_DAILY: {}
}

func _ready() -> void:
	# Integration point for Google Play Games Services or Steamworks.
	connected = false

func submit_score(board: String, key: String, score: float) -> void:
	var scores: Dictionary = local_scores.get(board, {})
	var best := float(scores.get(key, INF))
	if score < best:
		scores[key] = score
		local_scores[board] = scores

func get_best_score(board: String, key: String) -> float:
	var scores: Dictionary = local_scores.get(board, {})
	return float(scores.get(key, -1.0))
