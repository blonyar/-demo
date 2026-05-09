extends Node
class_name ActionResolver


@onready var battle_controller: BattleController = get_parent()
@onready var board_controller: BoardController = get_parent().get_node("BattlefieldPivot/BattlefieldRoot/Board")
@onready var status_manager: StatusManager = get_parent().get_node("StatusManager")
@onready var infection_system: InfectionSystem = get_parent().get_node("InfectionSystem")
@onready var terrain_manager: TerrainManager = get_parent().get_node("TerrainManager")


func apply_basic_attack(attacker: BattleUnit, target: BattleUnit) -> void:
	if not _validate_units(attacker, target):
		return
	if not attacker.has_action_points_for_attack():
		return
	var attack_data: Dictionary = attacker.get_attack_data()
	var damage: int = int(attack_data.get("damage", 0))
	var infection_bonus: int = 0
	var cover_level: int = battle_controller.board_controller.get_cover_level(attacker.grid_pos, target.grid_pos)
	if cover_level > 0 and battle_controller.board_controller.get_distance(attacker.grid_pos, target.grid_pos) > 1:
		damage = max(1, damage - cover_level)
	attacker.play_attack_feedback(board_controller.grid_to_world(target.grid_pos))
	if status_manager.has_status(target, "status_tactical_mark"):
		damage += 1
		status_manager.remove_status(target, "status_tactical_mark")
	if status_manager.has_status(target, "status_hunt_mark"):
		damage += 1
		infection_bonus += 1
	RuntimeLog.write_log("combat", "basic attack", {"attacker": attacker.get_id(), "target": target.get_id(), "damage": damage, "cover": cover_level, "from": [attacker.grid_pos.x, attacker.grid_pos.y], "to": [target.grid_pos.x, target.grid_pos.y]})
	target.take_damage(damage)
	if infection_bonus > 0 and target.is_alive():
		infection_system.add_infection(target, infection_bonus)
	attacker.mark_acted()
	battle_controller.after_action(attacker, target)


func apply_skill(user: BattleUnit, skill_data: Dictionary, target_unit: BattleUnit = null, target_cell: Vector2i = Vector2i(-1, -1)) -> void:
	if user == null or not is_instance_valid(user):
		return
	if skill_data.is_empty():
		return
	if not user.has_action_points_for(skill_data):
		return
	RuntimeLog.write_log("combat", "use skill", {"user": user.get_id(), "skill_id": str(skill_data.get("id", "")), "cell": [target_cell.x, target_cell.y], "target": "" if target_unit == null else target_unit.get_id()})

	var effect_data: Dictionary = skill_data.get("effect", {})
	var effect_type: String = str(effect_data.get("type", ""))
	var actual_target: BattleUnit = target_unit
	if skill_data.get("target_type", "") == "self":
		actual_target = user

	if actual_target != null and skill_data.has("damage"):
		user.play_attack_feedback(board_controller.grid_to_world(actual_target.grid_pos))
		actual_target.take_damage(skill_data.get("damage", 0))
		if actual_target.is_alive() and status_manager.has_status(actual_target, "status_hunt_mark"):
			infection_system.add_infection(actual_target, 1)
		if not actual_target.is_alive():
			actual_target = null

	for status_entry in skill_data.get("apply_status", []):
		if actual_target == null:
			continue
		var status_id: String = str(status_entry.get("status_id", ""))
		var value: int = int(status_entry.get("value", 1))
		var duration: int = int(status_entry.get("duration", 1))
		if status_id == "status_infection_stack":
			infection_system.add_infection(actual_target, value)
			actual_target.show_status_feedback("感染+%d" % value)
		else:
			status_manager.add_status(actual_target, status_id, value, duration)
			actual_target.show_status_feedback(Loc.get_status_name(status_id))

	for terrain_entry in skill_data.get("spawn_terrain", []):
		terrain_manager.spawn_terrain(target_cell, terrain_entry.get("terrain_id", ""), terrain_entry.get("duration", 1), user)

	if skill_data.has("push") and actual_target != null and is_instance_valid(actual_target) and actual_target.is_alive():
		var direction: Vector2i = _get_push_direction(user.grid_pos, actual_target.grid_pos)
		apply_push(actual_target, direction, skill_data.get("push", 0), {"source_unit": user, "skill_id": str(skill_data.get("id", ""))})

	if skill_data.get("self_move_to_target", false) and actual_target != null and is_instance_valid(actual_target) and actual_target.is_alive():
		var reposition_cell: Vector2i = _find_closest_open_cell(actual_target.grid_pos, user.grid_pos)
		if reposition_cell != user.grid_pos:
			move_unit(user, reposition_cell, {"movement_type": "dash", "forced": true, "source_unit": user, "skill_id": str(skill_data.get("id", ""))})

	match effect_type:
		"grant_extra_move":
			if actual_target != null and is_instance_valid(actual_target):
				actual_target.move_points_remaining = min(actual_target.get_move(), actual_target.move_points_remaining + max(1, int(effect_data.get("value", 1))))
				actual_target.has_moved = actual_target.move_points_remaining < actual_target.get_move()
				actual_target._update_turn_modulate()
				actual_target.show_status_feedback("机动+%d" % max(1, int(effect_data.get("value", 1))), Color(0.58, 0.88, 1.0, 1.0))
		"purify_terrain":
			terrain_manager.remove_terrain(target_cell)

	user.spend_action_points(user.get_skill_cost(skill_data))
	battle_controller.after_action(user, actual_target)


func apply_push(unit: BattleUnit, direction: Vector2i, steps: int, context: Dictionary = {}) -> Dictionary:
	if unit == null or not is_instance_valid(unit):
		return {}
	if direction == Vector2i.ZERO or steps <= 0:
		return {"start_cell": unit.grid_pos, "end_cell": unit.grid_pos, "steps_moved": 0, "terrain_triggers": []}
	var current_cell: Vector2i = unit.grid_pos
	var terrain_triggers: Array = []
	var steps_moved: int = 0
	for _i in range(steps):
		var next_cell: Vector2i = current_cell + direction
		if not board_controller.is_inside(next_cell):
			_apply_push_collision_damage(unit, next_cell, context, terrain_triggers)
			break
		if not _is_cell_open_for_unit(unit, next_cell):
			_apply_push_collision_damage(unit, next_cell, context, terrain_triggers)
			break
		var move_result: Dictionary = move_unit(unit, next_cell, {
			"movement_type": "push",
			"forced": true,
			"source_unit": context.get("source_unit", null),
			"skill_id": str(context.get("skill_id", "")),
			"skip_after_action": true
		})
		if not bool(move_result.get("moved", false)):
			break
		current_cell = next_cell
		steps_moved += 1
		var terrain_result: Dictionary = move_result.get("terrain_result", {})
		if not terrain_result.is_empty() and bool(terrain_result.get("triggered", false)):
			terrain_triggers.append(terrain_result)
	return {
		"start_cell": unit.grid_pos - direction * steps_moved,
		"end_cell": current_cell,
		"steps_moved": steps_moved,
		"terrain_triggers": terrain_triggers
	}


func _apply_push_collision_damage(unit: BattleUnit, blocked_cell: Vector2i, context: Dictionary, terrain_triggers: Array) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	var collision_damage: int = int(context.get("collision_damage", 1))
	if collision_damage <= 0:
		return
	unit.take_damage(collision_damage)
	terrain_triggers.append({
		"triggered": true,
		"terrain_id": "collision",
		"damage": collision_damage,
		"blocked_cell": blocked_cell,
		"notes": ["push_collision"]
	})


func move_unit(unit: BattleUnit, cell: Vector2i, context: Dictionary = {}) -> Dictionary:
	if unit == null or not is_instance_valid(unit):
		return {"moved": false}
	if unit.grid_pos == cell:
		return {"moved": false, "cell": cell, "terrain_result": {}}
	if not board_controller.is_inside(cell):
		return {"moved": false, "cell": unit.grid_pos, "terrain_result": {}}
	var allow_target_occupied: bool = bool(context.get("allow_target_occupied", false))
	if not _is_cell_open_for_unit(unit, cell) and not (allow_target_occupied and battle_controller.get_unit_at_cell(cell) == unit):
		return {"moved": false, "cell": unit.grid_pos, "terrain_result": {}}
	var previous_cell: Vector2i = unit.grid_pos
	var move_budget: int = int(context.get("move_budget", -1))
	if move_budget < 0:
		move_budget = unit.move_points_remaining if not bool(context.get("forced", false)) else board_controller.width * board_controller.height
	var path: Array[Vector2i] = board_controller.get_path_to_cell(previous_cell, cell, move_budget, allow_target_occupied)
	if path.is_empty():
		return {"moved": false, "cell": unit.grid_pos, "terrain_result": {}}
	var movement_tween: Tween = null
	if _should_animate_movement(context, path):
		var world_path: Array[Vector2] = []
		for path_index in range(1, path.size()):
			world_path.append(board_controller.grid_to_world(path[path_index]))
		movement_tween = unit.play_movement_path(world_path, _get_step_duration(context))
		if movement_tween != null:
			battle_controller.register_movement_tween(movement_tween)
	else:
		unit.position = board_controller.grid_to_world(cell)
	unit.set_grid_position(cell)
	if movement_tween == null:
		unit.position = board_controller.grid_to_world(cell)
	var terrain_result: Dictionary = terrain_manager.apply_on_enter(unit, cell, infection_system, status_manager, context)
	RuntimeLog.write_log("movement", "move unit", {
		"unit": unit.get_id(),
		"from": [previous_cell.x, previous_cell.y],
		"to": [cell.x, cell.y],
		"movement_type": str(context.get("movement_type", "move")),
		"forced": bool(context.get("forced", false))
	})
	if not bool(context.get("skip_after_action", false)):
		battle_controller.board_controller.queue_redraw()
	return {
		"moved": true,
		"from_cell": previous_cell,
		"cell": cell,
		"path": path.duplicate(),
		"terrain_result": terrain_result,
		"movement_tween": movement_tween
	}


func _should_animate_movement(context: Dictionary, path: Array[Vector2i]) -> bool:
	if path.size() <= 1:
		return false
	if bool(context.get("skip_animation", false)):
		return false
	var movement_type: String = str(context.get("movement_type", "move"))
	if movement_type.begins_with("qa_"):
		return false
	return movement_type == "move" or movement_type == "escort"


func _get_step_duration(context: Dictionary) -> float:
	var movement_type: String = str(context.get("movement_type", "move"))
	if movement_type == "escort":
		return 0.12
	return 0.09


func _get_push_direction(from_cell: Vector2i, to_cell: Vector2i) -> Vector2i:
	var delta: Vector2i = to_cell - from_cell
	if abs(delta.x) >= abs(delta.y) and delta.x != 0:
		return Vector2i(sign(delta.x), 0)
	if delta.y != 0:
		return Vector2i(0, sign(delta.y))
	return Vector2i.ZERO


func _is_cell_open_for_unit(unit: BattleUnit, cell: Vector2i) -> bool:
	if not board_controller.is_inside(cell):
		return false
	if board_controller.get_tile_id(cell) == "terrain_wall":
		return false
	if terrain_manager.is_blocking(cell):
		return false
	var occupant: BattleUnit = battle_controller.get_unit_at_cell(cell)
	return occupant == null or occupant == unit


func _find_closest_open_cell(target_cell: Vector2i, fallback_cell: Vector2i) -> Vector2i:
	var candidate_directions: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for offset in candidate_directions:
		var candidate: Vector2i = target_cell + offset
		if _is_cell_open_for_unit(null, candidate):
			return candidate
	return fallback_cell


func _validate_units(attacker: BattleUnit, target: BattleUnit) -> bool:
	return attacker != null and target != null and is_instance_valid(attacker) and is_instance_valid(target)
