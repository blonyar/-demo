extends Node
class_name UnitAI


var board_controller: BoardController


func choose_action(unit: BattleUnit, battle_controller: BattleController) -> Dictionary:
	var ai_type: String = str(unit.unit_data.get("ai_type", ""))
	match ai_type:
		"rush_and_infect":
			return _rush_and_infect(unit, battle_controller)
		"guard_nearest_human":
			return _guard_nearest_mutant(unit, battle_controller)
		"anchor_and_spawn":
			return _anchor_and_spawn(unit, battle_controller)
		"flank_and_jump":
			return _flank_and_jump(unit, battle_controller)
		_:
			return {"type": "wait"}


func _rush_and_infect(unit: BattleUnit, battle_controller: BattleController) -> Dictionary:
	var targets: Array[BattleUnit] = battle_controller.get_units_by_faction("human")
	targets.append_array(battle_controller.get_units_by_faction("neutral"))
	var objective_target_cell: Variant = _get_objective_target_cell(battle_controller)
	if objective_target_cell is Vector2i:
		var adjacent_target: BattleUnit = _get_adjacent_target(unit, targets)
		if adjacent_target != null:
			return {"type": "skill", "skill_id": "skill_mutant_bite", "target_cell": adjacent_target.grid_pos}
		var movement_cell: Vector2i = _choose_move_toward(unit, objective_target_cell, battle_controller)
		if movement_cell != unit.grid_pos:
			return {"type": "move", "target_cell": movement_cell}
	var target: BattleUnit = _get_closest_target(unit, targets)
	if target == null:
		return {"type": "wait"}
	if board_controller.get_distance(unit.grid_pos, target.grid_pos) <= 1:
		return {"type": "skill", "skill_id": "skill_mutant_bite", "target_cell": target.grid_pos}
	return {"type": "move", "target_cell": _choose_move_toward(unit, target.grid_pos, battle_controller)}


func _guard_nearest_mutant(unit: BattleUnit, battle_controller: BattleController) -> Dictionary:
	var target: BattleUnit = _get_closest_target(unit, battle_controller.get_units_by_faction("mutant"))
	if target == null:
		return {"type": "wait"}
	if board_controller.get_distance(unit.grid_pos, target.grid_pos) <= 1:
		return {"type": "attack", "target_cell": target.grid_pos}
	return {"type": "move", "target_cell": _choose_move_toward(unit, target.grid_pos, battle_controller)}


func _anchor_and_spawn(unit: BattleUnit, battle_controller: BattleController) -> Dictionary:
	var targets: Array[BattleUnit] = battle_controller.get_units_by_faction("human")
	targets.append_array(battle_controller.get_units_by_faction("neutral"))
	var target: BattleUnit = _get_closest_target(unit, targets)
	if target == null:
		return {"type": "wait"}
	if board_controller.get_distance(unit.grid_pos, target.grid_pos) <= 3:
		return {"type": "skill", "skill_id": "skill_mutant_spore_spit", "target_cell": target.grid_pos}
	return {"type": "move", "target_cell": _choose_move_toward(unit, target.grid_pos, battle_controller)}


func _flank_and_jump(unit: BattleUnit, battle_controller: BattleController) -> Dictionary:
	var human_targets: Array[BattleUnit] = battle_controller.get_units_by_faction("human")
	if human_targets.is_empty():
		return {"type": "wait"}
	var target: BattleUnit = _find_priority_backline_target(human_targets)
	if target == null:
		target = _get_closest_target(unit, human_targets)
	if target == null:
		return {"type": "wait"}
	if board_controller.get_distance(unit.grid_pos, target.grid_pos) <= 2:
		return {"type": "skill", "skill_id": "skill_mutant_pounce", "target_cell": target.grid_pos}
	return {"type": "move", "target_cell": _choose_move_toward(unit, target.grid_pos, battle_controller)}


func _get_adjacent_target(unit: BattleUnit, targets: Array[BattleUnit]) -> BattleUnit:
	for target in targets:
		if not is_instance_valid(target):
			continue
		if board_controller.get_distance(unit.grid_pos, target.grid_pos) <= 1:
			return target
	return null


func _get_objective_target_cell(battle_controller: BattleController) -> Variant:
	if battle_controller == null:
		return null
	var objective: Dictionary = battle_controller.current_encounter.get("objective", {})
	if str(objective.get("type", "")) != "survive_turns":
		return null
	var fail_coords: Array = objective.get("fail_if_enemy_reaches_tile", [])
	if fail_coords.size() < 2:
		return null
	return Vector2i(int(fail_coords[0]), int(fail_coords[1]))


func _get_closest_target(unit: BattleUnit, targets: Array[BattleUnit]) -> BattleUnit:
	var best_target: BattleUnit = null
	var best_distance: int = 99999
	for target in targets:
		if not is_instance_valid(target):
			continue
		var distance: int = board_controller.get_distance(unit.grid_pos, target.grid_pos)
		if distance < best_distance:
			best_distance = distance
			best_target = target
	return best_target


func _find_priority_backline_target(targets: Array[BattleUnit]) -> BattleUnit:
	var best: BattleUnit = null
	var best_score: int = -9999
	for target in targets:
		if not is_instance_valid(target):
			continue
		var score: int = 0
		var target_name: String = target.get_name_text()
		if target_name.find("射手") != -1:
			score += 8
		if target_name.find("工兵") != -1:
			score += 8
		if target.current_hp <= 3:
			score += 4
		if score > best_score:
			best_score = score
			best = target
	return best


func _choose_move_toward(unit: BattleUnit, target: Vector2i, battle_controller: BattleController) -> Vector2i:
	var origin: Vector2i = unit.grid_pos
	var candidates: Array[Vector2i] = board_controller.get_cells_in_move_range(origin, unit.get_move())
	var best: Vector2i = origin
	var best_distance: int = board_controller.get_distance(origin, target)
	var best_score: int = 99999
	for cell in candidates:
		if cell == origin:
			continue
		if not board_controller.is_walkable(cell):
			continue
		var move_cost: int = board_controller.get_move_cost(origin, cell, unit.get_move())
		if move_cost < 0:
			continue
		var distance: int = board_controller.get_distance(cell, target)
		var score: int = distance * 10 + _get_cell_risk(cell, battle_controller) + move_cost
		if score < best_score or (score == best_score and distance < best_distance):
			best_distance = distance
			best_score = score
			best = cell
	return best


func _get_cell_risk(cell: Vector2i, battle_controller: BattleController) -> int:
	if battle_controller == null or battle_controller.terrain_manager == null:
		return 0
	var terrain: Dictionary = battle_controller.terrain_manager.get_terrain_at(cell)
	var terrain_id: String = str(terrain.get("terrain_id", ""))
	match terrain_id:
		"terrain_pollution":
			return 8
		"terrain_fire_zone":
			return 7
		"terrain_electric_trap":
			return 5
		_:
			return 0
