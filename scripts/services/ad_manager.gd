extends Node

signal rewarded_granted(reward_id: String)
signal interstitial_shown

enum RewardType {
	CONTINUE,
	CHECKPOINT
}

var interstitial_every_failures: int = 4
var failures_since_last_interstitial: int = 0


func register_failure() -> void:
	failures_since_last_interstitial += 1
	if failures_since_last_interstitial >= interstitial_every_failures:
		show_interstitial()


func show_interstitial() -> void:
	failures_since_last_interstitial = 0
	interstitial_shown.emit()
	print("Interstitial ad would show here.")


func show_rewarded(reward_type: RewardType) -> void:
	var reward_id := ""
	match reward_type:
		RewardType.CONTINUE:
			reward_id = "continue_after_death"
		RewardType.CHECKPOINT:
			reward_id = "checkpoint_unlock"
	rewarded_granted.emit(reward_id)
	print("Rewarded ad granted: %s" % reward_id)
