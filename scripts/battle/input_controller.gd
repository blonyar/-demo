extends Node
class_name InputController

signal player_action_committed(action_type: String, payload: Dictionary)

var battle_controller: BattleController
var board_controller: BoardController
var action_resolver: ActionResolver
var battle_ui: BattleUI
var tutorial_gate: Callable = Callable()

var selected_unit: BattleUnit = null
var selected_skill: Dictionary = {}
var highlighted_move_cells: Array[Vector2i] = []
var hovered_cell: Vector2i = Vector2i(-1, -1)
var hovered_unit: BattleUnit = null
var hovered_path: Array[Vector2i] = []


func clear_selection() -> void:
	if selected_unit != null and is_instance_valid(selected_unit):
		selected_unit.set_selected(false)
	selected_unit = null
	selected_skill = {}
	highlighted_move_cells.clear()
	hovered_path.clear()
	battle_ui.clear_selection_info()
	battle_ui.set_undo_enabled(battle_controller.can_undo_last_action())
	update_hover(hovered_cell)
	board_controller.queue_redraw()


func select_unit(unit: BattleUnit, emit_action: bool = true) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	if unit.get_faction() != battle_controller.get_current_player_faction():
		return
	if not unit.can_take_turn_action():
		return
	if not _request_action_permission("select_unit", {
		"unit_id": unit.get_id(),
		"cell": [unit.grid_pos.x, unit.grid_pos.y]
	}):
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
	_refresh_hover_preview()
	board_controller.queue_redraw()
	if emit_action:
		emit_signal("player_action_committed", "select_unit", {
			"unit_id": unit.get_id(),
			"cell": [unit.grid_pos.x, unit.grid_pos.y]
		})


func select_skill_by_id(skill_id: String) -> void:
	if selected_unit == null:
		return
	selected_skill = battle_controller.config_loader.load_skill(skill_id)
	if selected_skill.is_empty():
		return
	if not selected_unit.can_act():
		battle_ui.set_message(Loc.tr_text("ui.skill_no_ap"))
		selected_skill = {}
		return
	if not selected_unit.has_action_points_for(selected_skill):
		battle_ui.set_message(Loc.tr_text("ui.skill_need_ap") % selected_unit.get_skill_cost(selected_skill))
		selected_skill = {}
		return
	if not _request_action_permission("select_skill", {
		"unit_id": selected_unit.get_id(),
		"skill_id": skill_id
	}):
		selected_skill = {}
		return
	battle_ui.show_selected_skill(selected_skill)
	battle_ui.show_skill_list(selected_unit.get_skills(), selected_unit, battle_controller.config_loader)
	RuntimeLog.write_log("input", "select skill", {"unit": selected_unit.get_id(), "skill_id": skill_id, "ap_cost": selected_unit.get_skill_cost(selected_skill), "ap_remaining": selected_unit.action_points})
	_refresh_hover_preview()
	board_controller.queue_redraw()
	emit_signal("player_action_committed", "select_skill", {
		"unit_id": selected_unit.get_id(),
		"skill_id": skill_id
	})


func handle_shortcut(index: int) -> void:
	if selected_unit == null:
		return
	var skills: Array = selected_unit.get_skills()
	if index < 0 or index >= skills.size():
		return
	select_skill_by_id(str(skills[index]))


func on_unit_clicked(unit: BattleUnit) -> void:
	if selected_unit != null and unit == selected_unit:
		if not selected_skill.is_empty() and str(selected_skill.get("target_type", "tile")) == "self":
			await try_use_selected_skill(unit.grid_pos)
			return
		clear_selection()
		show_enemy_or_hover_target(unit)
		return
	if selected_unit != null and unit != selected_unit and unit.get_faction() != battle_controller.get_current_player_faction():
		if selected_skill.is_empty() and selected_unit.has_action_points_for_attack() and battle_controller.is_unit_in_attack_range(selected_unit, unit):
			if not _request_action_permission("basic_attack", {
				"unit_id": selected_unit.get_id(),
				"target_unit_id": unit.get_id(),
				"cell": [unit.grid_pos.x, unit.grid_pos.y]
			}):
				return
			battle_controller.push_undo_snapshot("attack")
			action_resolver.apply_basic_attack(selected_unit, unit)
			emit_signal("player_action_committed", "basic_attack", {
				"unit_id": selected_unit.get_id(),
				"target_unit_id": unit.get_id(),
				"cell": [unit.grid_pos.x, unit.grid_pos.y]
			})
			clear_selection()
			await battle_controller.try_end_player_turn_if_needed()
			return
		if selected_skill.is_empty() and selected_unit.can_act() and not selected_unit.has_action_points_for_attack():
			battle_ui.set_message(Loc.tr_text("ui.attack_no_ap"))
			return
		if selected_skill.is_empty():
			clear_selection()
			show_enemy_or_hover_target(unit)
			return
		if not selected_skill.is_empty():
			var clicked_cell: Vector2i = unit.grid_pos
			if not _is_skill_click_valid(clicked_cell):
				clear_selection()
				show_enemy_or_hover_target(unit)
				return
			var resolved_cell: Vector2i = _resolve_skill_target_cell(clicked_cell)
			var target_unit: BattleUnit = battle_controller.get_unit_at_cell(resolved_cell)
			if not _is_skill_target_valid(resolved_cell, target_unit):
				clear_selection()
				show_enemy_or_hover_target(unit)
				return
			await try_use_selected_skill(clicked_cell)
			return

	if unit.get_faction() == battle_controller.get_current_player_faction():
		select_unit(unit)
	else:
		show_enemy_or_hover_target(unit)


func show_enemy_or_hover_target(unit: BattleUnit) -> void:
	battle_ui.show_target_unit(unit, battle_controller)


func update_hover(cell: Vector2i) -> void:
	if hovered_unit != null and is_instance_valid(hovered_unit):
		hovered_unit.set_hovered(false)
	hovered_cell = cell
	hovered_unit = null
	hovered_path.clear()
	if battle_controller == null or board_controller == null or battle_ui == null:
		return
	if not board_controller.is_inside(cell):
		_refresh_hover_preview()
		board_controller.queue_redraw()
		return
	hovered_unit = battle_controller.get_unit_at_cell(cell)
	if hovered_unit != null and is_instance_valid(hovered_unit):
		hovered_unit.set_hovered(true)
	if selected_unit != null and is_instance_valid(selected_unit) and selected_skill.is_empty() and hovered_unit == null and cell != selected_unit.grid_pos and highlighted_move_cells.has(cell):
		hovered_path = board_controller.get_path_to_cell(selected_unit.grid_pos, cell, selected_unit.move_points_remaining, true)
	_refresh_hover_preview()
	board_controller.queue_redraw()


func _refresh_hover_preview() -> void:
	if battle_ui == null or battle_controller == null or board_controller == null:
		return
	if not board_controller.is_inside(hovered_cell):
		_restore_primary_preview()
		return
	if selected_unit != null and is_instance_valid(selected_unit):
		if not selected_skill.is_empty():
			if hovered_unit != null and is_instance_valid(hovered_unit):
				battle_ui.show_skill_target_preview(selected_unit, selected_skill, hovered_unit, hovered_cell, battle_controller)
			else:
				battle_ui.show_skill_target_preview(selected_unit, selected_skill, null, hovered_cell, battle_controller)
			return
		if hovered_unit != null and is_instance_valid(hovered_unit) and hovered_unit != selected_unit:
			if hovered_unit.get_faction() != battle_controller.get_current_player_faction() and selected_unit.has_action_points_for_attack() and battle_controller.is_unit_in_attack_range(selected_unit, hovered_unit):
				battle_ui.show_attack_preview(selected_unit, hovered_unit, battle_controller)
			else:
				battle_ui.show_target_unit(hovered_unit, battle_controller)
			return
		if hovered_path.size() > 1:
			battle_ui.show_move_preview(selected_unit, hovered_cell, hovered_path, battle_controller)
			return
	_restore_primary_preview()


func _restore_primary_preview() -> void:
	if selected_unit != null and is_instance_valid(selected_unit):
		battle_ui.show_selected_unit(selected_unit, battle_controller)
		battle_ui.show_skill_list(selected_unit.get_skills(), selected_unit, battle_controller.config_loader)
		if not selected_skill.is_empty():
			battle_ui.show_selected_skill(selected_skill)
		return
	if hovered_unit != null and is_instance_valid(hovered_unit):
		battle_ui.show_target_unit(hovered_unit, battle_controller)
		return
	if board_controller != null and board_controller.is_inside(hovered_cell):
		battle_ui.show_hover_tile(hovered_cell, battle_controller)
		return
	battle_ui.clear_selection_info()


func on_grid_clicked(cell: Vector2i) -> void:
	if selected_unit == null:
		battle_ui.set_message("先选中一个可行动单位")
		return
	if cell == selected_unit.grid_pos:
		if not selected_skill.is_empty() and str(selected_skill.get("target_type", "tile")) == "self":
			await try_use_selected_skill(cell)
			return
		clear_selection()
		battle_ui.show_hover_tile(cell, battle_controller)
		return
	if selected_skill.is_empty():
		if not highlighted_move_cells.has(cell):
			clear_selection()
			battle_ui.show_hover_tile(cell, battle_controller)
			return
		await try_move_selected_unit(cell)
	else:
		if not _is_skill_click_valid(cell):
			clear_selection()
			battle_ui.show_hover_tile(cell, battle_controller)
			return
		var resolved_cell: Vector2i = _resolve_skill_target_cell(cell)
		var target_unit: BattleUnit = battle_controller.get_unit_at_cell(resolved_cell)
		if not _is_skill_target_valid(resolved_cell, target_unit):
			clear_selection()
			if target_unit != null and is_instance_valid(target_unit):
				show_enemy_or_hover_target(target_unit)
			else:
				battle_ui.show_hover_tile(cell, battle_controller)
			return
		await try_use_selected_skill(cell)


func try_move_selected_unit(cell: Vector2i) -> void:
	if not selected_unit.can_move():
		battle_ui.set_message("该单位本回合不能再移动")
		return
	if not highlighted_move_cells.has(cell):
		battle_ui.set_message("那里不在当前移动范围内")
		return
	var occupant: BattleUnit = battle_controller.get_unit_at_cell(cell)
	if occupant != null and occupant != selected_unit:
		battle_ui.set_message("目标格已被其他单位占据")
		return
	var move_cost: int = board_controller.get_move_cost(selected_unit.grid_pos, cell, selected_unit.move_points_remaining)
	if move_cost < 0:
		battle_ui.set_message("当前路径无法到达该格子")
		return
	if not _request_action_permission("move_unit", {
		"unit_id": selected_unit.get_id(),
		"from": [selected_unit.grid_pos.x, selected_unit.grid_pos.y],
		"cell": [cell.x, cell.y]
	}):
		return
	var moving_unit: BattleUnit = selected_unit
	battle_controller.push_undo_snapshot("move")
	var move_result: Dictionary = action_resolver.move_unit(moving_unit, cell, {"movement_type": "move", "forced": false, "move_budget": moving_unit.move_points_remaining})
	await _await_movement_if_needed(move_result)
	if not is_instance_valid(moving_unit) or not moving_unit.is_alive():
		clear_selection()
		battle_controller.refresh_ui_state()
		await battle_controller.try_end_player_turn_if_needed()
		return
	moving_unit.spend_move_points(move_cost)
	RuntimeLog.write_log("input", "move unit", {"unit": moving_unit.get_id(), "to": [cell.x, cell.y], "cost": move_cost, "remaining": moving_unit.move_points_remaining})
	battle_ui.set_message(_build_move_feedback_message(moving_unit, cell, move_result.get("terrain_result", {})))
	emit_signal("player_action_committed", "move_unit", {
		"unit_id": moving_unit.get_id(),
		"cell": [cell.x, cell.y]
	})
	select_unit(moving_unit, false)
	battle_controller.refresh_ui_state(moving_unit)
	await battle_controller.try_end_player_turn_if_needed()


func try_use_selected_skill(cell: Vector2i) -> void:
	if selected_skill.is_empty():
		return
	if not selected_unit.can_act():
		battle_ui.set_message("该单位本回合不能再施放技能")
		return
	if not selected_unit.has_action_points_for(selected_skill):
		battle_ui.set_message(Loc.tr_text("ui.skill_need_ap") % selected_unit.get_skill_cost(selected_skill))
		return
	if not board_controller.is_inside(cell):
		battle_ui.set_message("技能目标超出战场范围")
		return
	if not _is_skill_click_valid(cell):
		battle_ui.set_message(_build_invalid_skill_target_message(cell))
		return
	var resolved_cell: Vector2i = _resolve_skill_target_cell(cell)
	var target_unit: BattleUnit = battle_controller.get_unit_at_cell(resolved_cell)
	if not _is_skill_target_valid(resolved_cell, target_unit):
		battle_ui.set_message(_build_invalid_skill_target_message(cell))
		return
	if not _request_action_permission("use_skill", {
		"unit_id": selected_unit.get_id(),
		"skill_id": str(selected_skill.get("id", "")),
		"cell": [resolved_cell.x, resolved_cell.y],
		"target_unit_id": "" if target_unit == null else target_unit.get_id()
	}):
		return
	battle_controller.push_undo_snapshot("skill")
	RuntimeLog.write_log("input", "confirm skill", {"unit": selected_unit.get_id(), "skill_id": str(selected_skill.get("id", "")), "cell": [resolved_cell.x, resolved_cell.y], "ap_cost": selected_unit.get_skill_cost(selected_skill)})
	battle_ui.set_message(Loc.tr_text("ui.skill_used_line") % [Loc.get_unit_name(selected_unit.unit_data), Loc.get_skill_name(selected_skill)])
	action_resolver.apply_skill(selected_unit, selected_skill, target_unit, resolved_cell)
	emit_signal("player_action_committed", "use_skill", {
		"unit_id": selected_unit.get_id(),
		"skill_id": str(selected_skill.get("id", "")),
		"cell": [resolved_cell.x, resolved_cell.y],
		"target_unit_id": "" if target_unit == null else target_unit.get_id()
	})
	clear_selection()
	await battle_controller.try_end_player_turn_if_needed()


func _resolve_skill_target_cell(cell: Vector2i) -> Vector2i:
	var target_type: String = str(selected_skill.get("target_type", "tile"))
	if target_type == "self" and selected_unit != null and is_instance_valid(selected_unit):
		return selected_unit.grid_pos
	return cell


func _is_skill_click_valid(clicked_cell: Vector2i) -> bool:
	var target_type: String = str(selected_skill.get("target_type", "tile"))
	if target_type == "self":
		return selected_unit != null and is_instance_valid(selected_unit) and clicked_cell == selected_unit.grid_pos
	return true


func _is_skill_target_valid(cell: Vector2i, target_unit: BattleUnit) -> bool:
	if selected_unit == null or not is_instance_valid(selected_unit):
		return false
	var target_type: String = str(selected_skill.get("target_type", "tile"))
	var range_value: int = int(selected_skill.get("range", 0))
	if target_type == "self":
		return cell == selected_unit.grid_pos
	if range_value > 0 and board_controller.get_distance(selected_unit.grid_pos, cell) > range_value:
		return false
	if target_type == "unit":
		return target_unit != null and is_instance_valid(target_unit) and _does_skill_match_target_filter(target_unit)
	return board_controller.is_inside(cell)


func _does_skill_match_target_filter(target_unit: BattleUnit) -> bool:
	if target_unit == null or not is_instance_valid(target_unit):
		return false
	var target_filter: String = str(selected_skill.get("target_filter", "any"))
	match target_filter:
		"ally":
			return target_unit.get_faction() == selected_unit.get_faction()
		"enemy":
			return target_unit.get_faction() != selected_unit.get_faction() and target_unit.get_faction() != "neutral"
		_:
			return true


func _build_invalid_skill_target_message(clicked_cell: Vector2i) -> String:
	var target_type: String = str(selected_skill.get("target_type", "tile"))
	if target_type == "self":
		return "这个技能只能对自己施放"
	var resolved_cell: Vector2i = _resolve_skill_target_cell(clicked_cell)
	var range_value: int = int(selected_skill.get("range", 0))
	if range_value > 0 and board_controller.get_distance(selected_unit.grid_pos, resolved_cell) > range_value:
		return "超出技能范围"
	if target_type == "unit":
		var target_unit: BattleUnit = battle_controller.get_unit_at_cell(resolved_cell)
		if target_unit == null:
			return "这个技能需要指定单位目标"
		var target_filter: String = str(selected_skill.get("target_filter", "any"))
		if target_filter == "ally":
			return "这个技能只能对友军施放"
		if target_filter == "enemy":
			return "这个技能只能对敌人施放"
		return "当前目标不符合技能要求"
	return "当前格子不是有效技能目标"


func _request_action_permission(action_type: String, payload: Dictionary) -> bool:
	if tutorial_gate.is_null():
		return true
	var result: Variant = tutorial_gate.call(action_type, payload)
	if result is Dictionary:
		var allowed: bool = bool(result.get("allowed", true))
		if not allowed and battle_ui != null:
			var message_text: String = str(result.get("message", "")).strip_edges()
			if not message_text.is_empty():
				battle_ui.set_message(message_text)
			var help_text: String = str(result.get("help_text", "")).strip_edges()
			if not help_text.is_empty():
				battle_ui.set_help_text(help_text, true)
		return allowed
	if typeof(result) == TYPE_BOOL:
		return bool(result)
	return true


func _build_move_feedback_message(unit: BattleUnit, cell: Vector2i, terrain_result: Dictionary) -> String:
	var base_message: String = Loc.tr_text("ui.move_feedback_base") % [Loc.get_unit_name(unit.unit_data), cell.x, cell.y, unit.move_points_remaining]
	if terrain_result.is_empty() or not bool(terrain_result.get("triggered", false)):
		return base_message
	var terrain_name: String = Loc.get_terrain_name(str(terrain_result.get("terrain_id", "")))
	var details: Array[String] = [Loc.tr_text("ui.move_feedback_trigger") % terrain_name]
	var infection_added: int = int(terrain_result.get("infection_added", 0))
	if infection_added > 0:
		details.append(Loc.tr_text("ui.move_feedback_infection") % infection_added)
	var statuses_added: Array = terrain_result.get("statuses_added", [])
	if not statuses_added.is_empty():
		var status_names: Array[String] = []
		for status_id_variant in statuses_added:
			status_names.append(Loc.get_status_name(str(status_id_variant)))
		details.append(Loc.tr_text("ui.move_feedback_status") % "/".join(status_names))
	var damage: int = int(terrain_result.get("damage", 0))
	if damage > 0:
		details.append(Loc.tr_text("ui.move_feedback_damage") % damage)
	return "%s｜%s" % [base_message, ", ".join(details)]


func _await_movement_if_needed(move_result: Dictionary) -> void:
	var movement_tween: Variant = move_result.get("movement_tween", null)
	if movement_tween is Tween:
		await movement_tween.finished
