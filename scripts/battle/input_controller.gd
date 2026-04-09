extends Node
class_name InputController


var battle_controller: BattleController
var board_controller: BoardController
var action_resolver: ActionResolver
var battle_ui: BattleUI

var selected_unit: BattleUnit = null
var selected_skill: Dictionary = {}
var highlighted_move_cells: Array[Vector2i] = []
func clear_selection() -> void:
	if selected_unit != null and is_instance_valid(selected_unit):
		selected_unit.set_selected(false)
	selected_unit = null
	selected_skill = {}
	highlighted_move_cells.clear()
	battle_ui.clear_selection_info()
	battle_ui.set_undo_enabled(battle_controller.can_undo_last_action())
	board_controller.queue_redraw()


func select_unit(unit: BattleUnit) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	if unit.get_faction() != battle_controller.get_current_player_faction():
		return
	if not unit.can_take_turn_action():
		return
	clear_selection()
	selected_unit = unit
	selected_skill = {}
	selected_unit.set_selected(true)
	if unit.can_move():
		highlighted_move_cells = board_controller.get_cells_in_move_range(unit.grid_pos, unit.move_points_remaining)
	else:
		highlighted_move_cells = [unit.grid_pos]
	battle_ui.show_selected_unit(unit, battle_controller)
	battle_ui.show_skill_list(unit.get_skills(), unit, battle_controller.config_loader)
	battle_ui.show_move_cells(highlighted_move_cells)
	battle_ui.set_undo_enabled(battle_controller.can_undo_last_action())
	RuntimeLog.write_log("input", "select unit", {"unit": unit.get_id(), "pos": [unit.grid_pos.x, unit.grid_pos.y], "can_move": unit.can_move(), "can_act": unit.can_act(), "ap": unit.action_points})
	board_controller.queue_redraw()


func select_skill_by_id(skill_id: String) -> void:
	if selected_unit == null:
		return
	selected_skill = battle_controller.config_loader.load_skill(skill_id)
	if selected_skill.is_empty():
		return
	if not selected_unit.can_act():
		battle_ui.set_message("该单位行动点不足，不能再施放技能")
		selected_skill = {}
		return
	if not selected_unit.has_action_points_for(selected_skill):
		battle_ui.set_message("行动点不足：需要 %d 点" % selected_unit.get_skill_cost(selected_skill))
		selected_skill = {}
		return
	battle_ui.show_selected_skill(selected_skill)
	battle_ui.show_skill_list(selected_unit.get_skills(), selected_unit, battle_controller.config_loader)
	RuntimeLog.write_log("input", "select skill", {"unit": selected_unit.get_id(), "skill_id": skill_id, "ap_cost": selected_unit.get_skill_cost(selected_skill), "ap_remaining": selected_unit.action_points})
	board_controller.queue_redraw()


func handle_shortcut(index: int) -> void:
	if selected_unit == null:
		return
	var skills: Array = selected_unit.get_skills()
	if index < 0 or index >= skills.size():
		return
	select_skill_by_id(str(skills[index]))


func on_unit_clicked(unit: BattleUnit) -> void:
	if selected_unit != null and unit != selected_unit and unit.get_faction() != battle_controller.get_current_player_faction():
		if selected_skill.is_empty() and selected_unit.has_action_points_for_attack() and battle_controller.is_unit_in_attack_range(selected_unit, unit):
			battle_controller.push_undo_snapshot("attack")
			action_resolver.apply_basic_attack(selected_unit, unit)
			clear_selection()
			battle_controller.try_end_player_turn_if_needed()
			return
		if selected_skill.is_empty() and selected_unit.can_act() and not selected_unit.has_action_points_for_attack():
			battle_ui.set_message("当前行动点不足以发动普通攻击")
			return
		if not selected_skill.is_empty():
			try_use_selected_skill(unit.grid_pos)
			return

	if unit.get_faction() == battle_controller.get_current_player_faction():
		select_unit(unit)
	else:
		battle_ui.show_target_unit(unit, battle_controller)


func on_grid_clicked(cell: Vector2i) -> void:
	if selected_unit == null:
		return
	if selected_skill.is_empty():
		try_move_selected_unit(cell)
	else:
		try_use_selected_skill(cell)


func try_move_selected_unit(cell: Vector2i) -> void:
	if not selected_unit.can_move():
		return
	if not highlighted_move_cells.has(cell):
		return
	var occupant: BattleUnit = battle_controller.get_unit_at_cell(cell)
	if occupant != null and occupant != selected_unit:
		return
	var move_cost: int = board_controller.get_move_cost(selected_unit.grid_pos, cell, selected_unit.move_points_remaining)
	if move_cost < 0:
		return
	battle_controller.push_undo_snapshot("move")
	var move_result: Dictionary = action_resolver.move_unit(selected_unit, cell, {"movement_type": "move", "forced": false})
	selected_unit.spend_move_points(move_cost)
	RuntimeLog.write_log("input", "move unit", {"unit": selected_unit.get_id(), "to": [cell.x, cell.y], "cost": move_cost, "remaining": selected_unit.move_points_remaining})
	battle_ui.set_message(_build_move_feedback_message(selected_unit, cell, move_result.get("terrain_result", {})))
	select_unit(selected_unit)
	battle_controller.refresh_ui_state(selected_unit)
	battle_controller.try_end_player_turn_if_needed()


func try_use_selected_skill(cell: Vector2i) -> void:
	if selected_skill.is_empty():
		return
	if not selected_unit.can_act():
		return
	if not selected_unit.has_action_points_for(selected_skill):
		battle_ui.set_message("行动点不足：需要 %d 点" % selected_unit.get_skill_cost(selected_skill))
		return
	if not board_controller.is_inside(cell):
		return
	var target_unit: BattleUnit = battle_controller.get_unit_at_cell(cell)
	var target_type: String = str(selected_skill.get("target_type", "cell"))
	if target_type == "unit" and target_unit == null:
		return
	battle_controller.push_undo_snapshot("skill")
	RuntimeLog.write_log("input", "confirm skill", {"unit": selected_unit.get_id(), "skill_id": str(selected_skill.get("id", "")), "cell": [cell.x, cell.y], "ap_cost": selected_unit.get_skill_cost(selected_skill)})
	battle_ui.set_message("%s 使用了 %s" % [selected_unit.get_name_text(), selected_skill.get("name", selected_skill.get("id", "技能"))])
	action_resolver.apply_skill(selected_unit, selected_skill, target_unit, cell)
	clear_selection()
	battle_controller.try_end_player_turn_if_needed()


func _build_move_feedback_message(unit: BattleUnit, cell: Vector2i, terrain_result: Dictionary) -> String:
	var base_message: String = "%s 移动到 (%d,%d)，剩余移动 %d" % [unit.get_name_text(), cell.x, cell.y, unit.move_points_remaining]
	if terrain_result.is_empty() or not bool(terrain_result.get("triggered", false)):
		return base_message
	var terrain_name: String = Loc.get_terrain_name(str(terrain_result.get("terrain_id", "")))
	var details: Array[String] = ["触发%s" % terrain_name]
	var infection_added: int = int(terrain_result.get("infection_added", 0))
	if infection_added > 0:
		details.append("感染+%d" % infection_added)
	var statuses_added: Array = terrain_result.get("statuses_added", [])
	if not statuses_added.is_empty():
		var status_names: Array[String] = []
		for status_id_variant in statuses_added:
			status_names.append(Loc.get_status_name(str(status_id_variant)))
		details.append("附加%s" % "/".join(status_names))
	var damage: int = int(terrain_result.get("damage", 0))
	if damage > 0:
		details.append("伤害-%d" % damage)
	return "%s｜%s" % [base_message, "，".join(details)]
