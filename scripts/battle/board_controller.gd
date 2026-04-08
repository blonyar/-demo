extends Node2D
class_name BoardController


const CELL_SIZE: int = 64

var width: int = 8
var height: int = 8
var base_tile: String = "terrain_floor"
var tile_data: Dictionary = {}
var terrain_manager: TerrainManager = null


func build_map(map_data: Dictionary) -> void:
	width = map_data.get("width", 8)
	height = map_data.get("height", 8)
	base_tile = map_data.get("base_tile", "terrain_floor")
	tile_data.clear()

	for tile in map_data.get("tiles", []):
		var pos: Vector2i = Vector2i(int(tile.get("x", 0)), int(tile.get("y", 0)))
		tile_data[pos] = tile.get("tile_id", base_tile)

	queue_redraw()


func get_board_pixel_size() -> Vector2:
	return Vector2(width * CELL_SIZE, height * CELL_SIZE)


func _draw() -> void:
	for y in range(height):
		for x in range(width):
			var cell: Vector2i = Vector2i(x, y)
			var rect: Rect2 = Rect2(Vector2(x * CELL_SIZE, y * CELL_SIZE), Vector2(CELL_SIZE, CELL_SIZE))
			draw_rect(rect, _get_tile_color(cell), true)
			draw_rect(rect, Color(0.12, 0.12, 0.12, 0.8), false, 1.5)
			if terrain_manager != null:
				var terrain: Dictionary = terrain_manager.get_terrain_at(cell)
				if not terrain.is_empty():
					draw_rect(rect.grow(-6), terrain_manager.get_display_color(terrain.get("terrain_id", "")), true)

	var battle_controller: BattleController = get_parent() as BattleController
	if battle_controller == null:
		return
	if battle_controller.input_controller == null:
		return
	_draw_objective_markers(battle_controller)
	for cell in battle_controller.input_controller.highlighted_move_cells:
		var overlay_rect: Rect2 = Rect2(Vector2(cell.x * CELL_SIZE + 8, cell.y * CELL_SIZE + 8), Vector2(CELL_SIZE - 16, CELL_SIZE - 16))
		draw_rect(overlay_rect, Color(0.32, 0.64, 0.92, 0.35), true)
		draw_rect(overlay_rect, Color(0.68, 0.90, 1.0, 0.88), false, 2.0)
	if battle_controller.input_controller.selected_unit != null and is_instance_valid(battle_controller.input_controller.selected_unit):
		var selected_cell: Vector2i = battle_controller.input_controller.selected_unit.grid_pos
		var selected_rect: Rect2 = Rect2(Vector2(selected_cell.x * CELL_SIZE + 4, selected_cell.y * CELL_SIZE + 4), Vector2(CELL_SIZE - 8, CELL_SIZE - 8))
		draw_rect(selected_rect, Color(1.0, 0.90, 0.30, 0.18), true)
		draw_rect(selected_rect, Color(1.0, 0.90, 0.30, 1.0), false, 3.0)

	_draw_selected_skill_markers(battle_controller)

	for intent_unit_id in battle_controller.enemy_intents.keys():
		var intent: Dictionary = battle_controller.enemy_intents[intent_unit_id]
		var target_cell_variant: Variant = intent.get("target_cell", null)
		if target_cell_variant == null:
			continue
		var target_cell: Vector2i = target_cell_variant as Vector2i
		var intent_rect: Rect2 = Rect2(Vector2(target_cell.x * CELL_SIZE + 12, target_cell.y * CELL_SIZE + 12), Vector2(CELL_SIZE - 24, CELL_SIZE - 24))
		var fill_color: Color = Color(0.95, 0.72, 0.18, 0.45)
		var stroke_color: Color = Color(0.95, 0.72, 0.18, 0.95)
		match str(intent.get("type", "wait")):
			"attack":
				fill_color = Color(0.92, 0.22, 0.18, 0.30)
				stroke_color = Color(0.94, 0.28, 0.22, 0.95)
			"skill":
				fill_color = Color(0.70, 0.34, 0.92, 0.26)
				stroke_color = Color(0.74, 0.40, 0.98, 0.95)
			"move":
				fill_color = Color(0.24, 0.70, 0.95, 0.24)
				stroke_color = Color(0.24, 0.76, 1.0, 0.95)
		draw_rect(intent_rect, fill_color, true)
		draw_rect(intent_rect, stroke_color, false, 2.0)
		var source_unit: BattleUnit = null
		for unit in battle_controller.get_units_by_faction(battle_controller.get_current_enemy_faction()):
			if is_instance_valid(unit) and unit.get_id() == intent_unit_id:
				source_unit = unit
				break
		if source_unit != null:
			var from_pos: Vector2 = Vector2(source_unit.grid_pos.x * CELL_SIZE + CELL_SIZE * 0.5, source_unit.grid_pos.y * CELL_SIZE + CELL_SIZE * 0.5)
			var to_pos: Vector2 = Vector2(target_cell.x * CELL_SIZE + CELL_SIZE * 0.5, target_cell.y * CELL_SIZE + CELL_SIZE * 0.5)
			draw_line(from_pos, to_pos, stroke_color, 3.0)
		var center: Vector2 = intent_rect.get_center()
		match str(intent.get("type", "wait")):
			"attack":
				draw_circle(center, 6.0, Color(0.94, 0.28, 0.22, 0.95))
			"skill":
				draw_circle(center, 6.0, Color(0.70, 0.34, 0.92, 0.95))
			"move":
				draw_circle(center, 6.0, Color(0.24, 0.70, 0.95, 0.95))

	var hovered_unit: BattleUnit = battle_controller.get_unit_at_cell(world_to_grid(get_local_mouse_position()))
	if hovered_unit != null and battle_controller.input_controller.selected_unit != null:
		if battle_controller.is_unit_in_attack_range(battle_controller.input_controller.selected_unit, hovered_unit):
			var attack_rect: Rect2 = Rect2(Vector2(hovered_unit.grid_pos.x * CELL_SIZE + 10, hovered_unit.grid_pos.y * CELL_SIZE + 10), Vector2(CELL_SIZE - 20, CELL_SIZE - 20))
			draw_rect(attack_rect, Color(0.92, 0.22, 0.18, 0.40), true)

	_draw_board_legend(battle_controller)


func _get_tile_color(cell: Vector2i) -> Color:
	var tile_id: String = get_tile_id(cell)
	match tile_id:
		"terrain_wall":
			return Color(0.22, 0.24, 0.28, 1.0)
		"terrain_exit_point":
			return Color(0.42, 0.84, 0.70, 1.0)
		"terrain_objective_core":
			return Color(0.86, 0.70, 0.32, 1.0)
		"terrain_barricade_slot":
			return Color(0.49, 0.39, 0.19, 1.0)
		"terrain_pollution_slot":
			return Color(0.31, 0.49, 0.22, 1.0)
		_:
			return Color(0.79, 0.75, 0.66, 1.0)


func grid_to_world(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * CELL_SIZE + CELL_SIZE / 2, cell.y * CELL_SIZE + CELL_SIZE / 2)


func world_to_grid(pos: Vector2) -> Vector2i:
	var local_pos: Vector2 = to_local(pos)
	return Vector2i(floor(local_pos.x / CELL_SIZE), floor(local_pos.y / CELL_SIZE))


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func get_tile_id(cell: Vector2i) -> String:
	return tile_data.get(cell, base_tile)


func is_walkable(cell: Vector2i) -> bool:
	if not is_inside(cell):
		return false
	if get_tile_id(cell) == "terrain_wall":
		return false
	if terrain_manager != null and terrain_manager.is_blocking(cell):
		return false
	var battle_controller: BattleController = get_parent() as BattleController
	if battle_controller != null:
		var occupant: BattleUnit = battle_controller.get_unit_at_cell(cell)
		if occupant != null and is_instance_valid(occupant) and occupant.is_alive():
			return false
	return true


func get_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for next_cell in [cell + Vector2i.LEFT, cell + Vector2i.RIGHT, cell + Vector2i.UP, cell + Vector2i.DOWN]:
		if is_inside(next_cell):
			result.append(next_cell)
	return result


func get_cells_in_move_range(origin: Vector2i, move_points: int) -> Array[Vector2i]:
	var visited: Dictionary = {origin: 0}
	var frontier: Array[Vector2i] = [origin]
	var result: Array[Vector2i] = [origin]

	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		var current_cost: int = int(visited[current])
		for next_cell in get_neighbors(current):
			var next_cost: int = current_cost + 1
			if next_cost > move_points:
				continue
			if not is_walkable(next_cell):
				continue
			if visited.has(next_cell) and visited[next_cell] <= next_cost:
				continue
			visited[next_cell] = next_cost
			frontier.append(next_cell)
			if not result.has(next_cell):
				result.append(next_cell)

	return result


func get_move_cost(origin: Vector2i, target: Vector2i, move_points: int) -> int:
	if origin == target:
		return 0
	var visited: Dictionary = {origin: 0}
	var frontier: Array[Vector2i] = [origin]
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		var current_cost: int = int(visited[current])
		for next_cell in get_neighbors(current):
			var next_cost: int = current_cost + 1
			if next_cost > move_points:
				continue
			if not is_walkable(next_cell) and next_cell != target:
				continue
			if visited.has(next_cell) and int(visited[next_cell]) <= next_cost:
				continue
			visited[next_cell] = next_cost
			if next_cell == target:
				return next_cost
			frontier.append(next_cell)
	return -1


func get_distance(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)


func get_cover_level(attacker_cell: Vector2i, target_cell: Vector2i) -> int:
	var delta: Vector2i = attacker_cell - target_cell
	var cover_dir: Vector2i = Vector2i.ZERO
	if abs(delta.x) >= abs(delta.y) and delta.x != 0:
		cover_dir = Vector2i(sign(delta.x), 0)
	elif delta.y != 0:
		cover_dir = Vector2i(0, sign(delta.y))
	if cover_dir == Vector2i.ZERO:
		return 0
	var cover_cell: Vector2i = target_cell + cover_dir
	if not is_inside(cover_cell):
		return 0
	var tile_id: String = get_tile_id(cover_cell)
	if tile_id == "terrain_wall":
		return 2
	if terrain_manager != null:
		var terrain: Dictionary = terrain_manager.get_terrain_at(cover_cell)
		var terrain_id: String = str(terrain.get("terrain_id", ""))
		if terrain_id == "terrain_barricade":
			return 2
	if tile_id == "terrain_barricade_slot":
		return 1
	return 0


func _draw_objective_markers(battle_controller: BattleController) -> void:
	var objective: Dictionary = battle_controller.current_encounter.get("objective", {})
	var objective_type: String = str(objective.get("type", ""))
	if objective_type == "survive_turns":
		var fail_coords: Array = objective.get("fail_if_enemy_reaches_tile", [99, 99])
		if fail_coords.size() >= 2:
			var fail_cell: Vector2i = Vector2i(int(fail_coords[0]), int(fail_coords[1]))
			if is_inside(fail_cell):
				var fail_rect: Rect2 = Rect2(Vector2(fail_cell.x * CELL_SIZE + 6, fail_cell.y * CELL_SIZE + 6), Vector2(CELL_SIZE - 12, CELL_SIZE - 12))
				draw_rect(fail_rect, Color(0.95, 0.20, 0.20, 0.18), true)
				draw_rect(fail_rect, Color(1.0, 0.32, 0.20, 1.0), false, 3.0)
				draw_circle(fail_rect.get_center(), 6.0, Color(1.0, 0.95, 0.55, 1.0))
	elif objective_type == "infect_targets":
		for unit in battle_controller.get_all_living_units():
			if unit.get_faction() != "human" and unit.get_faction() != "neutral":
				continue
			var marker_rect: Rect2 = Rect2(Vector2(unit.grid_pos.x * CELL_SIZE + 10, unit.grid_pos.y * CELL_SIZE + 10), Vector2(CELL_SIZE - 20, CELL_SIZE - 20))
			draw_rect(marker_rect, Color(0.44, 0.86, 0.38, 0.16), true)
			draw_rect(marker_rect, Color(0.52, 0.94, 0.42, 0.92), false, 2.0)
	elif objective_type == "escort_neutral_to_exit":
		var exit_coords: Array = objective.get("exit_tile", [99, 99])
		if exit_coords.size() >= 2:
			var exit_tile: Vector2i = Vector2i(int(exit_coords[0]), int(exit_coords[1]))
			if is_inside(exit_tile):
				var exit_rect: Rect2 = Rect2(Vector2(exit_tile.x * CELL_SIZE + 6, exit_tile.y * CELL_SIZE + 6), Vector2(CELL_SIZE - 12, CELL_SIZE - 12))
				draw_rect(exit_rect, Color(0.34, 0.86, 0.66, 0.18), true)
				draw_rect(exit_rect, Color(0.44, 0.96, 0.76, 1.0), false, 3.0)
				draw_circle(exit_rect.get_center(), 6.0, Color(0.90, 1.0, 0.92, 1.0))
	elif objective_type == "reach_core_with_mutant":
		var core_coords: Array = objective.get("core_tile", [99, 99])
		if core_coords.size() >= 2:
			var core_tile: Vector2i = Vector2i(int(core_coords[0]), int(core_coords[1]))
			if is_inside(core_tile):
				var core_rect: Rect2 = Rect2(Vector2(core_tile.x * CELL_SIZE + 6, core_tile.y * CELL_SIZE + 6), Vector2(CELL_SIZE - 12, CELL_SIZE - 12))
				draw_rect(core_rect, Color(0.92, 0.32, 0.68, 0.16), true)
				draw_rect(core_rect, Color(0.98, 0.40, 0.76, 1.0), false, 3.0)
				draw_circle(core_rect.get_center(), 6.0, Color(1.0, 0.92, 0.98, 1.0))


func _draw_selected_skill_markers(battle_controller: BattleController) -> void:
	if battle_controller.input_controller == null:
		return
	var selected_unit: BattleUnit = battle_controller.input_controller.selected_unit
	if selected_unit == null or not is_instance_valid(selected_unit):
		return
	var selected_skill: Dictionary = battle_controller.input_controller.selected_skill
	if selected_skill.is_empty():
		return
	var range_value: int = int(selected_skill.get("range", 0))
	if range_value <= 0:
		return
	for y in range(height):
		for x in range(width):
			var cell: Vector2i = Vector2i(x, y)
			var distance: int = get_distance(selected_unit.grid_pos, cell)
			if distance > range_value:
				continue
			var marker_rect: Rect2 = Rect2(Vector2(x * CELL_SIZE + 16, y * CELL_SIZE + 16), Vector2(CELL_SIZE - 32, CELL_SIZE - 32))
			var target_type: String = str(selected_skill.get("target_type", "tile"))
			if target_type == "unit":
				var occupant: BattleUnit = battle_controller.get_unit_at_cell(cell)
				if occupant == null or not is_instance_valid(occupant):
					continue
				var is_enemy: bool = occupant.get_faction() != selected_unit.get_faction()
				var fill: Color = Color(0.90, 0.76, 0.20, 0.18) if is_enemy else Color(0.40, 0.70, 0.98, 0.18)
				var stroke: Color = Color(1.0, 0.84, 0.22, 0.92) if is_enemy else Color(0.44, 0.80, 1.0, 0.92)
				draw_rect(marker_rect, fill, true)
				draw_rect(marker_rect, stroke, false, 2.0)
			else:
				draw_rect(marker_rect, Color(0.78, 0.52, 0.96, 0.14), true)
				draw_rect(marker_rect, Color(0.86, 0.62, 1.0, 0.78), false, 1.5)


func _draw_board_legend(battle_controller: BattleController) -> void:
	if battle_controller == null or battle_controller.input_controller == null:
		return
	var rows: Array[String] = []
	var selected_skill: Dictionary = battle_controller.input_controller.selected_skill
	if not selected_skill.is_empty():
		if str(selected_skill.get("target_type", "tile")) == "unit":
			rows.append(Loc.tr_text("ui.board_legend_skill_unit"))
		else:
			rows.append(Loc.tr_text("ui.board_legend_skill_tile"))
	if not battle_controller.enemy_intents.is_empty():
		rows.append(Loc.tr_text("ui.board_legend_enemy_attack"))
		rows.append(Loc.tr_text("ui.board_legend_enemy_skill"))
		rows.append(Loc.tr_text("ui.board_legend_enemy_move"))
	if rows.is_empty():
		return
	var shown_rows: int = min(rows.size(), 3)
	var legend_rect: Rect2 = Rect2(Vector2(10, height * CELL_SIZE - 22.0 - shown_rows * 20.0), Vector2(236, 12.0 + shown_rows * 20.0))
	draw_rect(legend_rect, Color(0.06, 0.08, 0.10, 0.72), true)
	draw_rect(legend_rect, Color(0.82, 0.82, 0.82, 0.35), false, 1.5)
	for i in range(shown_rows):
		var row_text: String = rows[i]
		var y_pos: float = legend_rect.position.y + 18 + i * 20
		var color_chip: Color = Color(0.86, 0.62, 1.0, 0.95)
		if row_text == Loc.tr_text("ui.board_legend_skill_unit"):
			color_chip = Color(1.0, 0.84, 0.22, 0.95)
		elif row_text == Loc.tr_text("ui.board_legend_enemy_attack"):
			color_chip = Color(0.94, 0.28, 0.22, 0.95)
		elif row_text == Loc.tr_text("ui.board_legend_enemy_skill"):
			color_chip = Color(0.74, 0.40, 0.98, 0.95)
		elif row_text == Loc.tr_text("ui.board_legend_enemy_move"):
			color_chip = Color(0.24, 0.76, 1.0, 0.95)
		draw_circle(Vector2(legend_rect.position.x + 12, y_pos), 4.0, color_chip)
		draw_string(ThemeDB.fallback_font, Vector2(legend_rect.position.x + 24, y_pos + 5), row_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.96, 0.96, 0.96, 0.95))
