extends Node
class_name TurnController


signal player_turn_started(faction: String)
signal enemy_turn_started(faction: String)
signal turn_changed(turn_number: int, side: String)

var current_phase: String = "day"
var current_side: String = "human"
var turn_number: int = 1


func set_phase(phase_name: String) -> void:
	current_phase = phase_name
	turn_number = 1
	RuntimeLog.write_log("turn", "set phase", {"phase": phase_name})


func start_player_turn(player_faction: String) -> void:
	current_side = player_faction
	RuntimeLog.write_log("turn", "player turn", {"turn": turn_number, "side": player_faction})
	emit_signal("player_turn_started", player_faction)
	emit_signal("turn_changed", turn_number, current_side)


func start_enemy_turn(enemy_faction: String) -> void:
	current_side = enemy_faction
	RuntimeLog.write_log("turn", "enemy turn", {"turn": turn_number, "side": enemy_faction})
	emit_signal("enemy_turn_started", enemy_faction)
	emit_signal("turn_changed", turn_number, current_side)


func advance_turn_counter() -> void:
	turn_number += 1
	RuntimeLog.write_log("turn", "advance turn", {"turn": turn_number, "side": current_side})
	emit_signal("turn_changed", turn_number, current_side)
