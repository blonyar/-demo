extends Node2D
class_name BoardController


const CELL_SIZE: int = 64
const BOARD_BG: Color = Color(0.03, 0.05, 0.08, 1.0)
const GRID_LINE: Color = Color(0.16, 0.23, 0.31, 0.92)
const GRID_MINOR: Color = Color(0.52, 0.68, 0.84, 0.08)
const TILE_SHADOW: Color = Color(0.00, 0.00, 0.00, 0.24)
const TEXT_LIGHT: Color = Color(0.96, 0.97, 1.0, 0.95)
const TEXT_MUTED: Color = Color(0.74, 0.84, 0.94, 0.92)
const HOVER_FRIENDLY: Color = Color(0.52, 0.84, 1.0, 0.98)
const HOVER_HOSTILE: Color = Color(1.0, 0.82, 0.28, 0.98)
const INVALID_MARKER: Color = Color(1.0, 0.38, 0.34, 0.96)

var width: int = 8
var height: int = 8
var base_tile: String = "terrain_floor"
var tile_data: Dictionary = {}
var terrain_manager: TerrainManager = null
var battle_controller: BattleController = null
var tutorial_target_cell: Variant = null
var tutorial_target_unit_id: String = ""
var tutorial_target_cell_style: String = ""
var tutorial_target_unit_style: String = ""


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
	draw_rect(Rect2(Vector2.ZERO, Vector2(width * CELL_SIZE, height * CELL_SIZE)), BOARD_BG, true)
	for y in range(height):
		for x in range(width):
			var cell: Vector2i = Vector2i(x, y)
			var rect: Rect2 = Rect2(Vector2(x * CELL_SIZE, y * CELL_SIZE), Vector2(CELL_SIZE, CELL_SIZE))
			_draw_tile_surface(cell, rect)
			if terrain_manager != null:
				var terrain: Dictionary = terrain_manager.get_terrain_at(cell)
				if not terrain.is_empty():
					_draw_active_terrain_overlay(rect, terrain)
			_draw_tile_badge(cell, rect)

	if battle_controller == null:
		return
	if battle_controller.input_controller == null:
		return
	var hovered_cell: Vector2i = battle_controller.input_controller.hovered_cell
	var hovered_unit: BattleUnit = battle_controller.input_controller.hovered_unit
	_draw_objective_markers(battle_controller)
	_draw_unit_status_indicators(battle_controller)
	for cell in battle_controller.input_controller.highlighted_move_cells:
		var overlay_rect: Rect2 = Rect2(Vector2(cell.x * CELL_SIZE + 8, cell.y * CELL_SIZE + 8), Vector2(CELL_SIZE - 16, CELL_SIZE - 16))
		draw_rect(overlay_rect, Color(0.32, 0.64, 0.92, 0.35), true)
		draw_rect(overlay_rect, Color(0.68, 0.90, 1.0, 0.88), false, 2.0)
		_draw_move_cell_marker(overlay_rect, Color(0.84, 0.96, 1.0, 0.96))
	if battle_controller.input_controller.selected_unit != null and is_instance_valid(battle_controller.input_controller.selected_unit):
		var selected_cell: Vector2i = battle_controller.input_controller.selected_unit.grid_pos
		var selected_rect: Rect2 = Rect2(Vector2(selected_cell.x * CELL_SIZE + 4, selected_cell.y * CELL_SIZE + 4), Vector2(CELL_SIZE - 8, CELL_SIZE - 8))
		draw_rect(selected_rect, Color(1.0, 0.90, 0.30, 0.18), true)
		_draw_corner_frame(selected_rect, Color(1.0, 0.90, 0.30, 1.0), 3.0, 14.0)
		var selected_center: Vector2 = selected_rect.get_center()
		_draw_diamond(selected_center, 7.0, Color(1.0, 0.95, 0.72, 0.98))
	_draw_overwatch_telegraphs(battle_controller)
	_draw_selected_attack_markers(battle_controller)
	for index in range(max(battle_controller.input_controller.hovered_path.size() - 1, 0)):
		var path_cell: Vector2i = battle_controller.input_controller.hovered_path[index + 1]
		var path_rect: Rect2 = Rect2(Vector2(path_cell.x * CELL_SIZE + 16, path_cell.y * CELL_SIZE + 16), Vector2(CELL_SIZE - 32, CELL_SIZE - 32))
		draw_rect(path_rect, Color(0.94, 0.86, 0.42, 0.16), true)
		_draw_move_cell_marker(path_rect, Color(1.0, 0.92, 0.54, 0.94))
		var prev_cell: Vector2i = battle_controller.input_controller.hovered_path[index]
		draw_line(grid_to_world(prev_cell), grid_to_world(path_cell), Color(1.0, 0.92, 0.54, 0.62), 3.0)

	_draw_selected_skill_markers(battle_controller)
	_draw_tutorial_markers(battle_controller)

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
		_draw_corner_frame(intent_rect, stroke_color, 2.0, 10.0)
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
				_draw_target_reticle(intent_rect.grow(-8), Color(0.94, 0.28, 0.22, 0.95))
			"skill":
				_draw_diamond(center, 7.0, Color(0.74, 0.40, 0.98, 0.95))
				draw_circle(center, 2.5, Color(0.98, 0.92, 1.0, 0.95))
			"move":
				_draw_move_cell_marker(intent_rect, Color(0.24, 0.76, 1.0, 0.95))
	_draw_enemy_threat_badges(battle_controller)

	_draw_hover_focus(battle_controller, hovered_cell, hovered_unit)
	if hovered_unit != null and battle_controller.input_controller.selected_unit != null and battle_controller.input_controller.selected_skill.is_empty():
		if hovered_unit.get_faction() != battle_controller.get_current_player_faction() and battle_controller.input_controller.selected_unit.has_action_points_for_attack() and battle_controller.is_unit_in_attack_range(battle_controller.input_controller.selected_unit, hovered_unit):
			var attack_rect: Rect2 = Rect2(Vector2(hovered_unit.grid_pos.x * CELL_SIZE + 10, hovered_unit.grid_pos.y * CELL_SIZE + 10), Vector2(CELL_SIZE - 20, CELL_SIZE - 20))
			draw_rect(attack_rect, Color(0.92, 0.22, 0.18, 0.40), true)
			_draw_target_reticle(attack_rect, Color(0.96, 0.34, 0.28, 0.98))
		elif hovered_unit.get_faction() != battle_controller.get_current_player_faction() and hovered_unit.grid_pos != battle_controller.input_controller.selected_unit.grid_pos:
			_draw_invalid_action_marker(Rect2(Vector2(hovered_unit.grid_pos.x * CELL_SIZE + 12, hovered_unit.grid_pos.y * CELL_SIZE + 12), Vector2(CELL_SIZE - 24, CELL_SIZE - 24)), INVALID_MARKER)
	elif battle_controller.input_controller.selected_unit != null and is_instance_valid(battle_controller.input_controller.selected_unit) and battle_controller.input_controller.selected_skill.is_empty() and is_inside(hovered_cell):
		var selected_unit: BattleUnit = battle_controller.input_controller.selected_unit
		if hovered_cell != selected_unit.grid_pos and hovered_unit == null and not battle_controller.input_controller.highlighted_move_cells.has(hovered_cell):
			_draw_invalid_action_marker(Rect2(Vector2(hovered_cell.x * CELL_SIZE + 14, hovered_cell.y * CELL_SIZE + 14), Vector2(CELL_SIZE - 28, CELL_SIZE - 28)), Color(INVALID_MARKER.r, INVALID_MARKER.g, INVALID_MARKER.b, 0.82))

	_draw_skill_preview_panel(battle_controller)


func _get_tile_color(cell: Vector2i) -> Color:
	return _get_tile_palette(get_tile_id(cell)).get("base", Color(0.79, 0.75, 0.66, 1.0))


func _get_tile_palette(tile_id: String) -> Dictionary:
	match tile_id:
		"terrain_wall":
			return {
				"base": Color(0.23, 0.27, 0.34, 1.0),
				"inset": Color(0.31, 0.36, 0.44, 1.0),
				"accent": Color(0.72, 0.78, 0.84, 0.32),
				"stroke": Color(0.08, 0.11, 0.16, 0.95)
			}
		"terrain_exit_point":
			return {
				"base": Color(0.12, 0.27, 0.24, 1.0),
				"inset": Color(0.18, 0.46, 0.40, 1.0),
				"accent": Color(0.78, 0.98, 0.88, 0.90),
				"stroke": Color(0.04, 0.10, 0.09, 0.95)
			}
		"terrain_objective_core":
			return {
				"base": Color(0.30, 0.22, 0.08, 1.0),
				"inset": Color(0.62, 0.46, 0.14, 1.0),
				"accent": Color(1.0, 0.90, 0.52, 0.95),
				"stroke": Color(0.12, 0.08, 0.02, 0.95)
			}
		"terrain_barricade_slot":
			return {
				"base": Color(0.22, 0.17, 0.10, 1.0),
				"inset": Color(0.42, 0.30, 0.15, 1.0),
				"accent": Color(0.86, 0.70, 0.42, 0.80),
				"stroke": Color(0.10, 0.07, 0.04, 0.95)
			}
		"terrain_pollution_slot":
			return {
				"base": Color(0.20, 0.12, 0.08, 1.0),
				"inset": Color(0.40, 0.22, 0.10, 1.0),
				"accent": Color(0.92, 0.88, 0.30, 0.84),
				"stroke": Color(0.10, 0.05, 0.02, 0.95)
			}
		_:
			return {
				"base": Color(0.28, 0.33, 0.38, 1.0),
				"inset": Color(0.44, 0.49, 0.54, 1.0),
				"accent": Color(0.88, 0.92, 0.96, 0.18),
				"stroke": Color(0.08, 0.10, 0.14, 0.95)
			}


func _draw_tile_surface(cell: Vector2i, rect: Rect2) -> void:
	var tile_id: String = get_tile_id(cell)
	var palette: Dictionary = _get_tile_palette(tile_id)
	var outer_rect: Rect2 = rect.grow(-1)
	var inner_rect: Rect2 = rect.grow(-6)
	draw_rect(Rect2(outer_rect.position + Vector2(0, 2), outer_rect.size), TILE_SHADOW, true)
	draw_rect(outer_rect, palette.get("base", Color.WHITE), true)
	draw_rect(inner_rect, palette.get("inset", Color.WHITE), true)
	draw_line(Vector2(rect.position.x + 6, rect.position.y + 8), Vector2(rect.end.x - 6, rect.position.y + 8), palette.get("accent", Color.WHITE), 2.0)
	draw_rect(rect, palette.get("stroke", GRID_LINE), false, 2.0)
	_draw_tile_pattern(tile_id, rect, palette)


func _draw_tile_pattern(tile_id: String, rect: Rect2, palette: Dictionary) -> void:
	var accent: Color = palette.get("accent", Color.WHITE)
	match tile_id:
		"terrain_wall":
			for step in range(0, 5):
				var x_offset: float = rect.position.x + 10 + step * 11
				draw_line(Vector2(x_offset, rect.position.y + 18), Vector2(x_offset + 14, rect.position.y + 42), accent, 2.0)
			draw_rect(Rect2(rect.position + Vector2(12, 12), Vector2(CELL_SIZE - 24, 10)), Color(0.82, 0.88, 0.94, 0.18), true)
		"terrain_exit_point":
			draw_rect(rect.grow(-12), Color(0.78, 0.98, 0.90, 0.10), false, 3.0)
			draw_line(Vector2(rect.position.x + 20, rect.position.y + 32), Vector2(rect.position.x + 42, rect.position.y + 20), accent, 3.0)
			draw_line(Vector2(rect.position.x + 20, rect.position.y + 32), Vector2(rect.position.x + 42, rect.position.y + 44), accent, 3.0)
			draw_line(Vector2(rect.position.x + 20, rect.position.y + 32), Vector2(rect.position.x + 46, rect.position.y + 32), accent, 3.0)
		"terrain_objective_core":
			draw_circle(rect.get_center(), 12.0, Color(1.0, 0.92, 0.62, 0.30))
			draw_circle(rect.get_center(), 8.0, accent)
			draw_line(rect.get_center() + Vector2(-14, 0), rect.get_center() + Vector2(14, 0), Color(0.15, 0.11, 0.02, 0.90), 2.0)
			draw_line(rect.get_center() + Vector2(0, -14), rect.get_center() + Vector2(0, 14), Color(0.15, 0.11, 0.02, 0.90), 2.0)
		"terrain_barricade_slot":
			draw_rect(rect.grow(-14), Color(0.95, 0.82, 0.56, 0.12), false, 2.0)
			for step in range(0, 3):
				var y_pos: float = rect.position.y + 18 + step * 11
				draw_line(Vector2(rect.position.x + 18, y_pos), Vector2(rect.end.x - 18, y_pos), accent, 2.0)
		"terrain_pollution_slot":
			draw_circle(rect.get_center() + Vector2(-10, 2), 8.0, Color(0.86, 0.64, 0.18, 0.24))
			draw_circle(rect.get_center() + Vector2(8, -4), 6.0, accent)
			draw_circle(rect.get_center() + Vector2(16, 10), 4.0, Color(0.98, 0.96, 0.58, 0.78))
			for step in range(0, 3):
				var start_y: float = rect.position.y + 14 + step * 12
				draw_line(Vector2(rect.position.x + 14, start_y), Vector2(rect.position.x + 22, start_y + 6), Color(0.14, 0.08, 0.03, 0.70), 1.5)
		_:
			for step in range(0, 3):
				var inset_y: float = rect.position.y + 18 + step * 12
				draw_line(Vector2(rect.position.x + 14, inset_y), Vector2(rect.end.x - 14, inset_y), GRID_MINOR, 1.0)
			draw_rect(Rect2(rect.position + Vector2(12, 12), Vector2(CELL_SIZE - 24, CELL_SIZE - 24)), Color(0.94, 0.98, 1.0, 0.04), false, 1.0)


func _draw_active_terrain_overlay(rect: Rect2, terrain: Dictionary) -> void:
	var terrain_id: String = str(terrain.get("terrain_id", ""))
	var overlay_rect: Rect2 = rect.grow(-10)
	var fill_color: Color = terrain_manager.get_display_color(terrain_id)
	var stroke_color: Color = fill_color.lightened(0.28)
	draw_rect(overlay_rect, fill_color, true)
	draw_rect(overlay_rect, stroke_color, false, 2.0)
	match terrain_id:
		"terrain_fire_zone":
			draw_circle(overlay_rect.get_center() + Vector2(-5, 4), 6.0, Color(1.0, 0.86, 0.38, 0.88))
			draw_line(overlay_rect.get_center() + Vector2(-4, 10), overlay_rect.get_center() + Vector2(4, -8), Color(1.0, 0.98, 0.90, 0.95), 2.0)
			draw_line(overlay_rect.get_center() + Vector2(0, -4), overlay_rect.get_center() + Vector2(8, 10), Color(1.0, 0.62, 0.24, 0.95), 2.0)
		"terrain_electric_trap":
			draw_line(overlay_rect.get_center() + Vector2(-8, -10), overlay_rect.get_center() + Vector2(0, -2), Color(0.92, 0.98, 1.0, 0.96), 2.0)
			draw_line(overlay_rect.get_center() + Vector2(0, -2), overlay_rect.get_center() + Vector2(-4, 8), Color(0.92, 0.98, 1.0, 0.96), 2.0)
			draw_line(overlay_rect.get_center() + Vector2(-4, 8), overlay_rect.get_center() + Vector2(8, 0), Color(0.92, 0.98, 1.0, 0.96), 2.0)
		"terrain_barricade":
			for step in range(0, 3):
				var y_pos: float = overlay_rect.position.y + 10 + step * 9
				draw_line(Vector2(overlay_rect.position.x + 8, y_pos), Vector2(overlay_rect.end.x - 8, y_pos), Color(1.0, 0.96, 0.86, 0.92), 2.0)
		"terrain_pollution":
			draw_circle(overlay_rect.get_center() + Vector2(-6, 0), 7.0, Color(1.0, 0.88, 0.34, 0.84))
			draw_circle(overlay_rect.get_center() + Vector2(6, -4), 5.0, Color(1.0, 0.96, 0.62, 0.92))
			draw_circle(overlay_rect.get_center() + Vector2(10, 8), 3.0, Color(1.0, 0.96, 0.62, 0.92))
		"terrain_exit_point":
			draw_line(overlay_rect.get_center() + Vector2(-10, 0), overlay_rect.get_center() + Vector2(8, 0), Color(0.96, 1.0, 0.98, 0.96), 3.0)
			draw_line(overlay_rect.get_center() + Vector2(2, -8), overlay_rect.get_center() + Vector2(10, 0), Color(0.96, 1.0, 0.98, 0.96), 3.0)
			draw_line(overlay_rect.get_center() + Vector2(2, 8), overlay_rect.get_center() + Vector2(10, 0), Color(0.96, 1.0, 0.98, 0.96), 3.0)
		_:
			draw_circle(overlay_rect.get_center(), 6.0, stroke_color)
	var duration: int = int(terrain.get("duration", 0))
	if duration > 0:
		var pip_count: int = clampi(duration, 1, 3)
		for i in range(pip_count):
			var pip_pos: Vector2 = Vector2(overlay_rect.position.x + 10 + i * 8, overlay_rect.position.y + 10)
			draw_circle(pip_pos, 2.5, Color(1.0, 0.98, 0.92, 0.95))


func _draw_tile_badge(cell: Vector2i, rect: Rect2) -> void:
	var terrain_id: String = get_tile_id(cell)
	var badge_kind: String = ""
	var badge_color: Color = Color(0.72, 0.84, 0.94, 0.88)
	match terrain_id:
		"terrain_wall":
			badge_kind = "wall"
			badge_color = Color(0.90, 0.94, 1.0, 0.94)
		"terrain_exit_point":
			badge_kind = "exit"
			badge_color = Color(0.80, 1.0, 0.90, 0.96)
		"terrain_objective_core":
			badge_kind = "core"
			badge_color = Color(1.0, 0.92, 0.62, 0.96)
		"terrain_barricade_slot":
			badge_kind = "barricade"
			badge_color = Color(0.98, 0.84, 0.58, 0.96)
		"terrain_pollution_slot":
			badge_kind = "pollution"
			badge_color = Color(1.0, 0.92, 0.44, 0.96)
	if terrain_manager != null:
		var active_terrain: Dictionary = terrain_manager.get_terrain_at(cell)
		if not active_terrain.is_empty():
			match str(active_terrain.get("terrain_id", "")):
				"terrain_barricade":
					badge_kind = "barricade"
					badge_color = Color(1.0, 0.94, 0.82, 0.96)
				"terrain_fire_zone":
					badge_kind = "fire"
					badge_color = Color(1.0, 0.78, 0.42, 0.98)
				"terrain_electric_trap":
					badge_kind = "arc"
					badge_color = Color(0.88, 0.98, 1.0, 0.98)
				"terrain_pollution":
					badge_kind = "pollution"
					badge_color = Color(1.0, 0.96, 0.54, 0.98)
	if badge_kind.is_empty():
		return
	var chip_rect: Rect2 = Rect2(rect.position + Vector2(8, 8), Vector2(18, 18))
	_draw_symbol_chip(chip_rect, badge_kind, badge_color)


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
	var path: Array[Vector2i] = get_path_to_cell(origin, target, move_points, true)
	if path.is_empty():
		return -1
	return path.size() - 1


func get_path_to_cell(origin: Vector2i, target: Vector2i, move_points: int = -1, allow_target_occupied: bool = false) -> Array[Vector2i]:
	if origin == target:
		return [origin]
	if move_points < 0:
		move_points = width * height
	var costs: Dictionary = {origin: 0}
	var came_from: Dictionary = {origin: origin}
	var frontier: Array[Vector2i] = [origin]
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		var current_cost: int = int(costs[current])
		for next_cell in get_neighbors(current):
			var next_cost: int = current_cost + 1
			if next_cost > move_points:
				continue
			var can_enter: bool = is_walkable(next_cell)
			if next_cell == target and allow_target_occupied:
				can_enter = true
			if not can_enter and next_cell != target:
				continue
			if costs.has(next_cell) and int(costs[next_cell]) <= next_cost:
				continue
			costs[next_cell] = next_cost
			came_from[next_cell] = current
			if next_cell == target:
				return _reconstruct_path(came_from, origin, target)
			frontier.append(next_cell)
	return []


func _reconstruct_path(came_from: Dictionary, origin: Vector2i, target: Vector2i) -> Array[Vector2i]:
	if not came_from.has(target):
		return []
	var path: Array[Vector2i] = [target]
	var current: Vector2i = target
	while current != origin:
		current = came_from.get(current, origin) as Vector2i
		path.push_front(current)
	return path


func get_distance(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)


func set_tutorial_marker(target_cell: Variant = null, target_unit_id: String = "", cell_style: String = "", unit_style: String = "") -> void:
	tutorial_target_cell = target_cell
	tutorial_target_unit_id = target_unit_id
	tutorial_target_cell_style = cell_style
	tutorial_target_unit_style = unit_style
	queue_redraw()


func clear_tutorial_marker() -> void:
	tutorial_target_cell = null
	tutorial_target_unit_id = ""
	tutorial_target_cell_style = ""
	tutorial_target_unit_style = ""
	queue_redraw()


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
				_draw_corner_frame(fail_rect, Color(1.0, 0.32, 0.20, 1.0), 3.0, 12.0)
				_draw_invalid_action_marker(fail_rect.grow(-12), Color(1.0, 0.95, 0.55, 1.0))
	elif objective_type == "infect_targets":
		for unit in battle_controller.get_all_living_units():
			if unit.get_faction() != "human" and unit.get_faction() != "neutral":
				continue
			var marker_rect: Rect2 = Rect2(Vector2(unit.grid_pos.x * CELL_SIZE + 10, unit.grid_pos.y * CELL_SIZE + 10), Vector2(CELL_SIZE - 20, CELL_SIZE - 20))
			draw_rect(marker_rect, Color(0.44, 0.86, 0.38, 0.16), true)
			_draw_corner_frame(marker_rect, Color(0.52, 0.94, 0.42, 0.92), 2.0, 10.0)
			_draw_diamond(marker_rect.get_center(), 6.0, Color(0.92, 1.0, 0.84, 0.96))
	elif objective_type == "escort_neutral_to_exit":
		var exit_coords: Array = objective.get("exit_tile", [99, 99])
		if exit_coords.size() >= 2:
			var exit_tile: Vector2i = Vector2i(int(exit_coords[0]), int(exit_coords[1]))
			if is_inside(exit_tile):
				var exit_rect: Rect2 = Rect2(Vector2(exit_tile.x * CELL_SIZE + 6, exit_tile.y * CELL_SIZE + 6), Vector2(CELL_SIZE - 12, CELL_SIZE - 12))
				draw_rect(exit_rect, Color(0.34, 0.86, 0.66, 0.18), true)
				_draw_corner_frame(exit_rect, Color(0.44, 0.96, 0.76, 1.0), 3.0, 12.0)
				_draw_arrow_marker(exit_rect.get_center(), Color(0.90, 1.0, 0.92, 1.0), 10.0)
	elif objective_type == "reach_core_with_mutant":
		var core_coords: Array = objective.get("core_tile", [99, 99])
		if core_coords.size() >= 2:
			var core_tile: Vector2i = Vector2i(int(core_coords[0]), int(core_coords[1]))
			if is_inside(core_tile):
				var core_rect: Rect2 = Rect2(Vector2(core_tile.x * CELL_SIZE + 6, core_tile.y * CELL_SIZE + 6), Vector2(CELL_SIZE - 12, CELL_SIZE - 12))
				draw_rect(core_rect, Color(0.92, 0.32, 0.68, 0.16), true)
				_draw_corner_frame(core_rect, Color(0.98, 0.40, 0.76, 1.0), 3.0, 12.0)
				_draw_diamond(core_rect.get_center(), 7.0, Color(1.0, 0.92, 0.98, 1.0))


func _draw_overwatch_telegraphs(battle_controller: BattleController) -> void:
	if battle_controller == null or battle_controller.input_controller == null:
		return
	var overwatch_units: Array[BattleUnit] = []
	var overwatch_unit_ids: Dictionary = {}
	var register_overwatch_unit := func(unit: BattleUnit) -> void:
		if unit == null or not is_instance_valid(unit):
			return
		var unit_id: int = unit.get_instance_id()
		if overwatch_unit_ids.has(unit_id):
			return
		overwatch_unit_ids[unit_id] = true
		overwatch_units.append(unit)
	for unit in battle_controller.get_units_by_faction(battle_controller.get_current_player_faction()):
		if unit == null or not is_instance_valid(unit):
			continue
		if unit.statuses.has("status_overwatch_ready"):
			register_overwatch_unit.call(unit)
	var selected_unit: BattleUnit = battle_controller.input_controller.selected_unit
	var selected_skill: Dictionary = battle_controller.input_controller.selected_skill
	if selected_unit != null and is_instance_valid(selected_unit) and not selected_skill.is_empty():
		var selected_skill_id: String = str(selected_skill.get("id", ""))
		if selected_skill_id == "skill_human_overwatch":
			register_overwatch_unit.call(selected_unit)
		elif selected_skill_id == "skill_hero_day_hold_line":
			var hovered_cell: Vector2i = battle_controller.input_controller.hovered_cell
			var hovered_unit: BattleUnit = battle_controller.get_unit_at_cell(hovered_cell)
			if hovered_unit != null and is_instance_valid(hovered_unit) and hovered_unit.get_faction() == selected_unit.get_faction():
				register_overwatch_unit.call(hovered_unit)
	if overwatch_units.is_empty():
		return
	var overwatch_range: int = battle_controller.get_overwatch_range()
	var coverage_counts: Dictionary = {}
	for overwatch_unit in overwatch_units:
		if overwatch_unit == null or not is_instance_valid(overwatch_unit):
			continue
		_draw_hover_badge(overwatch_unit.grid_pos, Loc.tr_text("ui.overwatch_badge") % overwatch_range, Color(0.86, 0.62, 1.0, 0.98))
		for y in range(height):
			for x in range(width):
				var cell: Vector2i = Vector2i(x, y)
				var distance: int = get_distance(overwatch_unit.grid_pos, cell)
				if distance <= 0 or distance > overwatch_range:
					continue
				coverage_counts[cell] = int(coverage_counts.get(cell, 0)) + 1
	for cell_variant in coverage_counts.keys():
		var cell: Vector2i = cell_variant as Vector2i
		var count: int = int(coverage_counts[cell])
		var coverage_rect: Rect2 = Rect2(Vector2(cell.x * CELL_SIZE + 18, cell.y * CELL_SIZE + 18), Vector2(CELL_SIZE - 36, CELL_SIZE - 36))
		draw_rect(coverage_rect, Color(0.74, 0.42, 0.98, 0.08), true)
		_draw_corner_frame(coverage_rect, Color(0.82, 0.60, 1.0, 0.34), 1.2, 6.0)
		_draw_diamond(coverage_rect.get_center(), 4.0, Color(0.88, 0.76, 1.0, 0.62))
		if count > 1:
			_draw_hover_badge(cell, Loc.tr_text("ui.overwatch_stack_badge") % count, Color(0.90, 0.76, 1.0, 0.98))


func _draw_selected_attack_markers(battle_controller: BattleController) -> void:
	if battle_controller == null or battle_controller.input_controller == null:
		return
	var selected_unit: BattleUnit = battle_controller.input_controller.selected_unit
	if selected_unit == null or not is_instance_valid(selected_unit):
		return
	if not battle_controller.input_controller.selected_skill.is_empty():
		return
	if not selected_unit.has_action_points_for_attack():
		return
	var attack_data: Dictionary = selected_unit.get_attack_data()
	var min_range: int = int(attack_data.get("range_min", 1))
	var max_range: int = int(attack_data.get("range_max", 1))
	_draw_hover_badge(selected_unit.grid_pos, Loc.tr_text("ui.attack_range_badge") % [min_range, max_range], Color(0.98, 0.48, 0.42, 0.98))
	var selected_center: Vector2 = grid_to_world(selected_unit.grid_pos)
	for y in range(height):
		for x in range(width):
			var cell: Vector2i = Vector2i(x, y)
			var distance: int = get_distance(selected_unit.grid_pos, cell)
			if distance < min_range or distance > max_range:
				continue
			var range_rect: Rect2 = Rect2(Vector2(x * CELL_SIZE + 20, y * CELL_SIZE + 20), Vector2(CELL_SIZE - 40, CELL_SIZE - 40))
			draw_rect(range_rect, Color(0.94, 0.30, 0.24, 0.08), true)
			_draw_corner_frame(range_rect, Color(0.96, 0.40, 0.34, 0.26), 1.2, 6.0)
			if distance == min_range or distance == max_range:
				_draw_hover_badge(cell, "A%d" % distance, Color(0.98, 0.54, 0.48, 0.86))
	for unit in battle_controller.get_all_living_units():
		if unit == null or not is_instance_valid(unit) or unit == selected_unit:
			continue
		if unit.get_faction() == battle_controller.get_current_player_faction():
			continue
		if not battle_controller.is_unit_in_attack_range(selected_unit, unit):
			continue
		var distance: int = get_distance(selected_unit.grid_pos, unit.grid_pos)
		var attack_rect: Rect2 = Rect2(Vector2(unit.grid_pos.x * CELL_SIZE + 12, unit.grid_pos.y * CELL_SIZE + 12), Vector2(CELL_SIZE - 24, CELL_SIZE - 24))
		draw_rect(attack_rect, Color(0.92, 0.22, 0.18, 0.18), true)
		_draw_corner_frame(attack_rect, Color(0.96, 0.34, 0.28, 0.94), 2.0, 9.0)
		_draw_target_reticle(attack_rect.grow(-6), Color(0.96, 0.34, 0.28, 0.96))
		draw_line(selected_center, attack_rect.get_center(), Color(0.96, 0.34, 0.28, 0.18), 1.5)
		_draw_hover_badge(unit.grid_pos, Loc.tr_text("ui.attack_distance_badge") % distance, Color(0.98, 0.54, 0.48, 0.98))


func _draw_enemy_threat_badges(battle_controller: BattleController) -> void:
	var grouped_intents: Dictionary = _group_enemy_intents_by_cell(battle_controller)
	for cell_variant in grouped_intents.keys():
		var cell: Vector2i = cell_variant as Vector2i
		var payload: Dictionary = grouped_intents[cell]
		var count: int = int(payload.get("count", 0))
		if count <= 1:
			continue
		var severity: String = str(payload.get("severity", "move"))
		var chip_color: Color = _get_enemy_intent_stroke_color(severity)
		var unit_on_cell: BattleUnit = battle_controller.get_unit_at_cell(cell)
		var chip_pos: Vector2 = Vector2(cell.x * CELL_SIZE + CELL_SIZE - 24, cell.y * CELL_SIZE + 8)
		if unit_on_cell != null and is_instance_valid(unit_on_cell):
			chip_pos.y += 4.0
		var chip_rect: Rect2 = Rect2(chip_pos, Vector2(18, 14))
		draw_rect(chip_rect, Color(0.04, 0.07, 0.11, 0.90), true)
		draw_rect(chip_rect, Color(chip_color.r, chip_color.g, chip_color.b, 0.88), false, 1.2)
		draw_string(ThemeDB.fallback_font, chip_rect.position + Vector2(4, 11), "×%d" % count, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, chip_color)
		if severity != "move":
			draw_circle(chip_rect.position + Vector2(3, 3), 1.5, chip_color)


func _group_enemy_intents_by_cell(battle_controller: BattleController) -> Dictionary:
	var result: Dictionary = {}
	for intent in battle_controller.enemy_intents.values():
		var target_cell_variant: Variant = intent.get("target_cell", null)
		if target_cell_variant == null:
			continue
		var target_cell: Vector2i = target_cell_variant as Vector2i
		if not result.has(target_cell):
			result[target_cell] = {
				"count": 0,
				"severity": "move"
			}
		var payload: Dictionary = result[target_cell]
		payload["count"] = int(payload.get("count", 0)) + 1
		var intent_type: String = str(intent.get("type", "move"))
		if _get_enemy_intent_priority(intent_type) > _get_enemy_intent_priority(str(payload.get("severity", "move"))):
			payload["severity"] = intent_type
		result[target_cell] = payload
	return result


func _get_enemy_intent_priority(intent_type: String) -> int:
	match intent_type:
		"attack":
			return 3
		"skill":
			return 2
		"move":
			return 1
		_:
			return 0


func _get_enemy_intent_stroke_color(intent_type: String) -> Color:
	match intent_type:
		"attack":
			return Color(0.94, 0.28, 0.22, 0.95)
		"skill":
			return Color(0.74, 0.40, 0.98, 0.95)
		"move":
			return Color(0.24, 0.76, 1.0, 0.95)
		_:
			return TEXT_MUTED


func _draw_selected_skill_markers(battle_controller: BattleController) -> void:
	if battle_controller.input_controller == null:
		return
	var selected_unit: BattleUnit = battle_controller.input_controller.selected_unit
	if selected_unit == null or not is_instance_valid(selected_unit):
		return
	var selected_skill: Dictionary = battle_controller.input_controller.selected_skill
	if selected_skill.is_empty():
		return
	var target_type: String = str(selected_skill.get("target_type", "tile"))
	var selected_center: Vector2 = Vector2(selected_unit.grid_pos.x * CELL_SIZE + CELL_SIZE * 0.5, selected_unit.grid_pos.y * CELL_SIZE + CELL_SIZE * 0.5)
	var source_ring: Rect2 = Rect2(Vector2(selected_unit.grid_pos.x * CELL_SIZE + 8, selected_unit.grid_pos.y * CELL_SIZE + 8), Vector2(CELL_SIZE - 16, CELL_SIZE - 16))
	draw_rect(source_ring, Color(0.98, 0.92, 0.36, 0.10), true)
	_draw_corner_frame(source_ring, Color(1.0, 0.92, 0.38, 0.94), 2.5, 12.0)
	_draw_skill_header_badge(selected_unit.grid_pos, _build_skill_target_badge_text(selected_skill), _get_skill_badge_color(selected_skill, selected_unit))
	if target_type == "self":
		var self_cell: Vector2i = selected_unit.grid_pos
		var self_rect: Rect2 = Rect2(Vector2(self_cell.x * CELL_SIZE + 12, self_cell.y * CELL_SIZE + 12), Vector2(CELL_SIZE - 24, CELL_SIZE - 24))
		draw_rect(self_rect, Color(0.34, 0.86, 0.66, 0.16), true)
		_draw_corner_frame(self_rect, Color(0.52, 0.98, 0.78, 0.92), 2.0, 10.0)
		_draw_diamond(self_rect.get_center(), 6.0, Color(0.54, 0.98, 0.78, 0.98))
		_draw_hover_badge(self_cell, "自己", Color(0.54, 0.98, 0.78, 0.98))
		return
	var range_value: int = int(selected_skill.get("range", 0))
	if range_value <= 0:
		range_value = 1
	var target_filter: String = str(selected_skill.get("target_filter", "any"))
	for y in range(height):
		for x in range(width):
			var cell: Vector2i = Vector2i(x, y)
			var distance: int = get_distance(selected_unit.grid_pos, cell)
			if distance > range_value:
				continue
			var marker_rect: Rect2 = Rect2(Vector2(x * CELL_SIZE + 16, y * CELL_SIZE + 16), Vector2(CELL_SIZE - 32, CELL_SIZE - 32))
			var envelope_fill: Color = Color(0.78, 0.52, 0.96, 0.09)
			var envelope_stroke: Color = Color(0.86, 0.62, 1.0, 0.34)
			if target_type == "unit":
				envelope_fill = Color(0.88, 0.64, 0.22, 0.08) if target_filter == "enemy" else Color(0.36, 0.72, 1.0, 0.08)
				envelope_stroke = Color(1.0, 0.82, 0.24, 0.30) if target_filter == "enemy" else Color(0.48, 0.82, 1.0, 0.30)
			draw_rect(marker_rect, envelope_fill, true)
			_draw_corner_frame(marker_rect, envelope_stroke, 1.2, 6.0)
			if distance > 0:
				draw_line(selected_center, marker_rect.get_center(), Color(envelope_stroke.r, envelope_stroke.g, envelope_stroke.b, 0.10), 1.0)
			if distance == range_value or distance == 1:
				_draw_hover_badge(cell, "S%d" % distance, _get_skill_badge_color(selected_skill, selected_unit))
			if target_type == "unit":
				var occupant: BattleUnit = battle_controller.get_unit_at_cell(cell)
				if occupant == null or not is_instance_valid(occupant):
					continue
				if target_filter == "ally" and occupant.get_faction() != selected_unit.get_faction():
					continue
				if target_filter == "enemy" and (occupant.get_faction() == selected_unit.get_faction() or occupant.get_faction() == "neutral"):
					continue
				var is_enemy: bool = occupant.get_faction() != selected_unit.get_faction()
				var fill: Color = Color(0.90, 0.76, 0.20, 0.18) if is_enemy else Color(0.40, 0.70, 0.98, 0.18)
				var stroke: Color = Color(1.0, 0.84, 0.22, 0.92) if is_enemy else Color(0.44, 0.80, 1.0, 0.92)
				draw_rect(marker_rect, fill, true)
				_draw_corner_frame(marker_rect, stroke, 2.0, 8.0)
				if is_enemy:
					_draw_target_reticle(marker_rect, stroke)
				else:
					_draw_diamond(marker_rect.get_center(), 5.0, stroke)
				draw_line(selected_center, marker_rect.get_center(), Color(stroke.r, stroke.g, stroke.b, 0.24), 1.5)
			else:
				draw_rect(marker_rect, Color(0.78, 0.52, 0.96, 0.14), true)
				_draw_corner_frame(marker_rect, Color(0.86, 0.62, 1.0, 0.78), 1.5, 8.0)
				_draw_diamond(marker_rect.get_center(), 4.0, Color(0.94, 0.82, 1.0, 0.92))
				draw_line(selected_center, marker_rect.get_center(), Color(0.86, 0.62, 1.0, 0.14), 1.0)
	var hovered_cell: Vector2i = battle_controller.input_controller.hovered_cell
	if is_inside(hovered_cell) and _is_valid_skill_hover_cell(battle_controller, selected_unit, selected_skill, hovered_cell, range_value):
		var hovered_rect: Rect2 = Rect2(Vector2(hovered_cell.x * CELL_SIZE + 6, hovered_cell.y * CELL_SIZE + 6), Vector2(CELL_SIZE - 12, CELL_SIZE - 12))
		draw_rect(hovered_rect, Color(1.0, 1.0, 1.0, 0.06), true)
		_draw_corner_frame(hovered_rect, _get_skill_badge_color(selected_skill, selected_unit), 2.0, 12.0)
		_draw_hover_badge(hovered_cell, "R%d" % get_distance(selected_unit.grid_pos, hovered_cell), _get_skill_badge_color(selected_skill, selected_unit))
	elif is_inside(hovered_cell):
		var invalid_rect: Rect2 = Rect2(Vector2(hovered_cell.x * CELL_SIZE + 12, hovered_cell.y * CELL_SIZE + 12), Vector2(CELL_SIZE - 24, CELL_SIZE - 24))
		_draw_invalid_action_marker(invalid_rect, Color(INVALID_MARKER.r, INVALID_MARKER.g, INVALID_MARKER.b, 0.88))


func _draw_unit_status_indicators(battle_controller: BattleController) -> void:
	for unit in battle_controller.get_all_living_units():
		if unit == null or not is_instance_valid(unit):
			continue
		var status_tokens: Array[Dictionary] = _build_unit_status_tokens(unit)
		if status_tokens.is_empty():
			continue
		var max_tokens: int = min(status_tokens.size(), 3)
		for index in range(max_tokens):
			var token: Dictionary = status_tokens[index]
			var chip_rect: Rect2 = Rect2(Vector2(unit.grid_pos.x * CELL_SIZE + 8 + index * 16, unit.grid_pos.y * CELL_SIZE + CELL_SIZE - 18), Vector2(14, 12))
			draw_rect(chip_rect, Color(0.04, 0.07, 0.11, 0.82), true)
			draw_rect(chip_rect, token.get("color", TEXT_MUTED), false, 1.0)
			draw_string(ThemeDB.fallback_font, chip_rect.position + Vector2(2, 10), str(token.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, token.get("color", TEXT_LIGHT))


func _build_unit_status_tokens(unit: BattleUnit) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var status_ids: Array[String] = []
	for status_id_variant in unit.statuses.keys():
		status_ids.append(str(status_id_variant))
	status_ids.sort()
	for status_id in status_ids:
		match str(status_id):
			"status_tactical_mark":
				result.append({"text": "T", "color": Color(0.44, 0.80, 1.0, 0.98)})
			"status_hunt_mark":
				result.append({"text": "H", "color": Color(1.0, 0.84, 0.22, 0.98)})
			"status_overwatch_ready":
				result.append({"text": "OW", "color": Color(0.86, 0.62, 1.0, 0.98)})
			"status_slowed_by_net":
				result.append({"text": "SN", "color": Color(0.84, 0.96, 1.0, 0.98)})
			"status_soaked_pollution":
				result.append({"text": "SO", "color": Color(0.98, 0.94, 0.44, 0.98)})
			"status_infection_stack":
				var infection_payload: Variant = unit.statuses.get(status_id, {})
				var infection_value: int = int((infection_payload as Dictionary).get("value", 0)) if infection_payload is Dictionary else 0
				result.append({"text": "I%d" % infection_value, "color": Color(0.92, 1.0, 0.60, 0.98)})
			"status_critical_infection":
				result.append({"text": "CR", "color": Color(1.0, 0.56, 0.56, 0.98)})
	if unit.statuses.is_empty() and unit.is_hero():
		result.append({"text": "★", "color": Color(1.0, 0.88, 0.40, 0.98)})
	return result


func _draw_hover_unit_panel(battle_controller: BattleController, hovered_unit: BattleUnit) -> void:
	if hovered_unit == null or not is_instance_valid(hovered_unit):
		return
	var lines: Array[String] = []
	var faction_text: String = hovered_unit.get_faction().capitalize()
	lines.append("%s · %s" % [_build_unit_hover_tag(hovered_unit), faction_text])
	lines.append("HP %d | MV %d | AP %d" % [hovered_unit.current_hp, hovered_unit.move_points_remaining, hovered_unit.action_points])
	var status_tokens: Array[Dictionary] = _build_unit_status_tokens(hovered_unit)
	if not status_tokens.is_empty():
		var token_texts: Array[String] = []
		for token in status_tokens:
			token_texts.append(str(token.get("text", "")))
		lines.append("状态 %s" % "/".join(token_texts))
	var max_width: float = 0.0
	for line in lines:
		max_width = max(max_width, ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x)
	var panel_width: float = clampf(max_width + 18.0, 138.0, 220.0)
	var panel_height: float = 14.0 + lines.size() * 16.0
	var panel_x: float = clampf(hovered_unit.grid_pos.x * CELL_SIZE + CELL_SIZE + 8.0, 10.0, width * CELL_SIZE - panel_width - 10.0)
	var panel_y: float = clampf(hovered_unit.grid_pos.y * CELL_SIZE + 18.0, 10.0, height * CELL_SIZE - panel_height - 10.0)
	var panel_rect: Rect2 = Rect2(Vector2(panel_x, panel_y), Vector2(panel_width, panel_height))
	var panel_color: Color = Color(0.07, 0.10, 0.15, 0.92)
	var border_color: Color = Color(0.44, 0.80, 1.0, 0.82) if hovered_unit.get_faction() == battle_controller.get_current_player_faction() else Color(1.0, 0.84, 0.22, 0.82)
	draw_rect(panel_rect, panel_color, true)
	draw_rect(panel_rect, border_color, false, 1.5)
	for index in range(lines.size()):
		draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(8, 14 + index * 16), lines[index], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, TEXT_LIGHT)


func _build_unit_hover_tag(unit: BattleUnit) -> String:
	var tag: String = unit.get_name_text().strip_edges()
	if tag.length() > 10:
		return tag.substr(0, 10)
	return tag


func _draw_skill_preview_panel(battle_controller: BattleController) -> void:
	if battle_controller == null or battle_controller.input_controller == null:
		return
	var selected_skill: Dictionary = battle_controller.input_controller.selected_skill
	var selected_unit: BattleUnit = battle_controller.input_controller.selected_unit
	if selected_skill.is_empty() or selected_unit == null or not is_instance_valid(selected_unit):
		return
	var hovered_cell: Vector2i = battle_controller.input_controller.hovered_cell
	if not is_inside(hovered_cell):
		return
	var range_value: int = int(selected_skill.get("range", 0))
	if not _is_valid_skill_hover_cell(battle_controller, selected_unit, selected_skill, hovered_cell, range_value):
		return
	var lines: Array[String] = _build_skill_preview_lines(battle_controller, selected_unit, selected_skill, hovered_cell)
	if lines.is_empty():
		return
	var max_width: float = 0.0
	for line in lines:
		max_width = max(max_width, ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
	var panel_width: float = clampf(max_width + 18.0, 160.0, 280.0)
	var panel_height: float = 14.0 + lines.size() * 18.0
	var panel_x: float = clampf(hovered_cell.x * CELL_SIZE + CELL_SIZE + 10.0, 10.0, width * CELL_SIZE - panel_width - 10.0)
	var panel_y: float = clampf(hovered_cell.y * CELL_SIZE + 6.0, 10.0, height * CELL_SIZE - panel_height - 10.0)
	var panel_rect: Rect2 = Rect2(Vector2(panel_x, panel_y), Vector2(panel_width, panel_height))
	draw_rect(panel_rect, Color(0.04, 0.07, 0.11, 0.90), true)
	draw_rect(panel_rect, _get_skill_badge_color(selected_skill, selected_unit), false, 1.5)
	for index in range(lines.size()):
		draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(8, 15 + index * 18), lines[index], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TEXT_LIGHT)


func _build_skill_preview_lines(battle_controller: BattleController, selected_unit: BattleUnit, selected_skill: Dictionary, hovered_cell: Vector2i) -> Array[String]:
	var lines: Array[String] = []
	lines.append(_build_skill_legend_row(selected_skill))
	var hovered_unit: BattleUnit = battle_controller.get_unit_at_cell(hovered_cell)
	var resolved_target: BattleUnit = hovered_unit
	if str(selected_skill.get("target_type", "tile")) == "self":
		resolved_target = selected_unit
	if resolved_target != null and is_instance_valid(resolved_target):
		lines.append("目标:%s" % resolved_target.get_name_text())
	else:
		lines.append("目标:地格")
	var forecast: Dictionary = _forecast_skill_outcome(battle_controller, selected_unit, selected_skill, hovered_cell, resolved_target)
	var damage: int = int(forecast.get("damage", 0))
	if damage > 0:
		lines.append("直接伤害:%d" % damage)
	var damage_notes: Array[String] = forecast.get("damage_notes", [])
	if not damage_notes.is_empty():
		lines.append("修正:%s" % "/".join(damage_notes))
	var push_steps: int = int(forecast.get("push_steps", 0))
	if push_steps > 0:
		var landing_cell: Vector2i = forecast.get("push_end_cell", hovered_cell) as Vector2i
		lines.append("击退:%d → (%d,%d)" % [push_steps, landing_cell.x, landing_cell.y])
		if bool(forecast.get("push_collision", false)):
			lines.append("碰撞:%d" % int(forecast.get("collision_damage", 0)))
	var total_damage: int = int(forecast.get("total_damage", 0))
	if total_damage > damage:
		lines.append("总损伤:%d" % total_damage)
	var apply_status: Array[String] = forecast.get("status_names", [])
	if not apply_status.is_empty():
		lines.append("附加:%s" % "/".join(apply_status))
	var removed_statuses: Array[String] = forecast.get("removed_status_names", [])
	if not removed_statuses.is_empty():
		lines.append("消耗:%s" % "/".join(removed_statuses))
	var terrain_names: Array[String] = forecast.get("terrain_names", [])
	if not terrain_names.is_empty():
		lines.append("地形:%s" % "/".join(terrain_names))
	var terrain_trigger_summary: String = str(forecast.get("terrain_trigger_summary", "")).strip_edges()
	if not terrain_trigger_summary.is_empty():
		lines.append("落点预估:%s" % terrain_trigger_summary)
	var self_move_summary: String = str(forecast.get("self_move_summary", "")).strip_edges()
	if not self_move_summary.is_empty():
		lines.append("自移预估:%s" % self_move_summary)
	var effect_notes: Array[String] = forecast.get("effect_notes", [])
	if not effect_notes.is_empty():
		lines.append("效果:%s" % "/".join(effect_notes))
	return lines


func _forecast_skill_outcome(battle_controller: BattleController, selected_unit: BattleUnit, selected_skill: Dictionary, hovered_cell: Vector2i, target_unit: BattleUnit) -> Dictionary:
	var forecast: Dictionary = {
		"damage": 0,
		"total_damage": 0,
		"damage_notes": [],
		"push_steps": int(selected_skill.get("push", 0)),
		"push_end_cell": hovered_cell,
		"push_collision": false,
		"collision_damage": 0,
		"status_names": [],
		"removed_status_names": [],
		"terrain_names": [],
		"terrain_trigger_summary": "",
		"self_move_summary": "",
		"effect_notes": []
	}
	var actual_target: BattleUnit = target_unit
	if str(selected_skill.get("target_type", "tile")) == "self":
		actual_target = selected_unit
	var damage: int = int(selected_skill.get("damage", 0))
	var damage_notes: Array[String] = []
	if actual_target != null and is_instance_valid(actual_target):
		if damage > 0 and battle_controller.status_manager.has_status(actual_target, "status_hunt_mark"):
			damage_notes.append("命中后感染+1")
	forecast["damage"] = damage
	forecast["total_damage"] = damage
	forecast["damage_notes"] = damage_notes
	var status_names: Array[String] = []
	for status_entry_variant in selected_skill.get("apply_status", []):
		var status_entry: Dictionary = status_entry_variant
		status_names.append(Loc.get_status_name(str(status_entry.get("status_id", ""))))
	forecast["status_names"] = status_names
	var terrain_names: Array[String] = []
	for terrain_entry_variant in selected_skill.get("spawn_terrain", []):
		var terrain_entry: Dictionary = terrain_entry_variant
		terrain_names.append(Loc.get_terrain_name(str(terrain_entry.get("terrain_id", ""))))
	forecast["terrain_names"] = terrain_names
	var effect_notes: Array[String] = []
	match str(selected_skill.get("effect", {}).get("type", "")):
		"grant_extra_move":
			effect_notes.append("额外移动")
		"purify_terrain":
			effect_notes.append("净化地形")
	if bool(selected_skill.get("self_move_to_target", false)):
		effect_notes.append("贴近目标")
	forecast["effect_notes"] = effect_notes
	var push_steps: int = int(selected_skill.get("push", 0))
	if push_steps > 0 and actual_target != null and is_instance_valid(actual_target):
		var push_result: Dictionary = _forecast_push_result(battle_controller, selected_unit, actual_target, push_steps)
		forecast["push_end_cell"] = push_result.get("end_cell", hovered_cell)
		forecast["push_collision"] = bool(push_result.get("collision", false))
		forecast["collision_damage"] = int(push_result.get("collision_damage", 0))
		forecast["terrain_trigger_summary"] = str(push_result.get("terrain_summary", ""))
		forecast["total_damage"] = int(forecast.get("damage", 0)) + int(push_result.get("terrain_damage", 0)) + int(push_result.get("collision_damage", 0))
		if int(push_result.get("terrain_damage", 0)) > 0:
			var push_notes: Array[String] = forecast.get("damage_notes", [])
			push_notes.append("位移地形伤害+%d" % int(push_result.get("terrain_damage", 0)))
			forecast["damage_notes"] = push_notes
	elif actual_target == null and terrain_names.is_empty() and battle_controller.terrain_manager.get_terrain_at(hovered_cell).is_empty():
		forecast["terrain_trigger_summary"] = "安全"
	else:
		forecast["terrain_trigger_summary"] = _describe_terrain_trigger(battle_controller, hovered_cell, actual_target, str(selected_skill.get("effect", {}).get("type", "")) == "purify_terrain")
	if bool(selected_skill.get("self_move_to_target", false)) and actual_target != null and is_instance_valid(actual_target):
		var reposition_cell: Vector2i = _forecast_reposition_cell(battle_controller, actual_target.grid_pos, selected_unit.grid_pos)
		forecast["self_move_summary"] = "(%d,%d) %s" % [reposition_cell.x, reposition_cell.y, _describe_terrain_trigger(battle_controller, reposition_cell, selected_unit)]
	return forecast


func _forecast_push_result(battle_controller: BattleController, source_unit: BattleUnit, target_unit: BattleUnit, push_steps: int) -> Dictionary:
	var direction: Vector2i = target_unit.grid_pos - source_unit.grid_pos
	if abs(direction.x) >= abs(direction.y) and direction.x != 0:
		direction = Vector2i(sign(direction.x), 0)
	elif direction.y != 0:
		direction = Vector2i(0, sign(direction.y))
	else:
		direction = Vector2i.ZERO
	var current_cell: Vector2i = target_unit.grid_pos
	var collision: bool = false
	var terrain_notes: Array[String] = []
	var terrain_damage: int = 0
	for _step in range(push_steps):
		var next_cell: Vector2i = current_cell + direction
		if not battle_controller.board_controller.is_inside(next_cell):
			collision = true
			break
		var occupant: BattleUnit = battle_controller.get_unit_at_cell(next_cell)
		if battle_controller.board_controller.get_tile_id(next_cell) == "terrain_wall" or battle_controller.terrain_manager.is_blocking(next_cell) or (occupant != null and occupant != target_unit):
			collision = true
			break
		current_cell = next_cell
		var step_summary: String = _describe_terrain_trigger(battle_controller, current_cell, target_unit)
		if not step_summary.is_empty() and step_summary != "安全" and not terrain_notes.has(step_summary):
			terrain_notes.append(step_summary)
		terrain_damage += int(_forecast_terrain_result(battle_controller, current_cell, target_unit).get("damage", 0))
	return {
		"end_cell": current_cell,
		"collision": collision,
		"collision_damage": 1 if collision else 0,
		"terrain_summary": " / ".join(terrain_notes) if not terrain_notes.is_empty() else "安全",
		"terrain_damage": terrain_damage
	}


func _describe_terrain_trigger(battle_controller: BattleController, cell: Vector2i, target_unit: BattleUnit, purify_target: bool = false) -> String:
	if purify_target:
		return "净化后安全"
	var forecast: Dictionary = _forecast_terrain_result(battle_controller, cell, target_unit)
	if forecast.is_empty():
		return "安全"
	var terrain_name: String = Loc.get_terrain_name(str(forecast.get("terrain_id", "")))
	var notes: Array[String] = [terrain_name]
	var damage: int = int(forecast.get("damage", 0))
	if damage > 0:
		notes.append("伤害%d" % damage)
	var infection_added: int = int(forecast.get("infection_added", 0))
	if infection_added > 0:
		notes.append("感染+%d" % infection_added)
	var statuses_added: Array = forecast.get("statuses_added", [])
	if not statuses_added.is_empty():
		var localized_statuses: Array[String] = []
		for status_id_variant in statuses_added:
			localized_statuses.append(Loc.get_status_name(str(status_id_variant)))
		notes.append("/".join(localized_statuses))
	for note_variant in forecast.get("notes", []):
		var note_text: String = str(note_variant).strip_edges()
		if not note_text.is_empty():
			notes.append(note_text)
	if notes.size() == 1:
		notes.append("通过安全")
	return "/".join(notes)



func _forecast_terrain_result(battle_controller: BattleController, cell: Vector2i, target_unit: BattleUnit) -> Dictionary:
	var terrain: Dictionary = battle_controller.terrain_manager.get_terrain_at(cell)
	if terrain.is_empty():
		return {}
	var terrain_id: String = str(terrain.get("terrain_id", ""))
	var terrain_data: Dictionary = battle_controller.terrain_manager._load_terrain_definition(terrain_id)
	var results: Dictionary = {
		"terrain_id": terrain_id,
		"damage": 0,
		"infection_added": 0,
		"statuses_added": [],
		"notes": []
	}
	if terrain_data.is_empty() or target_unit == null or not is_instance_valid(target_unit):
		return results
	var triggers: Array = terrain.get("effect_data", {}).get("on_enter", terrain_data.get("effect_data", {}).get("on_enter", []))
	for trigger_variant in triggers:
		var trigger: Dictionary = trigger_variant
		if not battle_controller.terrain_manager._trigger_matches_unit(trigger, target_unit, battle_controller.status_manager):
			continue
		results["damage"] = int(results.get("damage", 0)) + int(trigger.get("damage", 0))
		results["infection_added"] = int(results.get("infection_added", 0)) + int(trigger.get("infection", 0))
		var added_statuses: Array = results.get("statuses_added", [])
		for status_entry_variant in trigger.get("apply_status", []):
			var status_entry: Dictionary = status_entry_variant
			var status_id: String = str(status_entry.get("status_id", "")).strip_edges()
			if not status_id.is_empty():
				added_statuses.append(status_id)
		results["statuses_added"] = added_statuses
		var notes: Array = results.get("notes", [])
		var note_text: String = str(trigger.get("note", "")).strip_edges()
		if not note_text.is_empty():
			notes.append(note_text)
		results["notes"] = notes
	return results


func _forecast_reposition_cell(battle_controller: BattleController, target_cell: Vector2i, fallback_cell: Vector2i) -> Vector2i:
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var candidate: Vector2i = target_cell + offset
		if not battle_controller.board_controller.is_inside(candidate):
			continue
		if battle_controller.board_controller.get_tile_id(candidate) == "terrain_wall":
			continue
		if battle_controller.terrain_manager.is_blocking(candidate):
			continue
		var occupant: BattleUnit = battle_controller.get_unit_at_cell(candidate)
		if occupant == null:
			return candidate
	return fallback_cell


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
		rows.append(_build_skill_legend_row(selected_skill))
	if not battle_controller.enemy_intents.is_empty():
		rows.append(Loc.tr_text("ui.board_legend_enemy_attack"))
		rows.append(Loc.tr_text("ui.board_legend_enemy_skill"))
		rows.append(Loc.tr_text("ui.board_legend_enemy_move"))
		rows.append(Loc.tr_text("ui.board_legend_enemy_focus_stack"))
	if rows.is_empty():
		return
	var shown_rows: int = min(rows.size(), 5)
	var legend_rect: Rect2 = Rect2(Vector2(10, height * CELL_SIZE - 26.0 - shown_rows * 22.0), Vector2(278, 16.0 + shown_rows * 22.0))
	draw_rect(legend_rect, Color(0.04, 0.07, 0.11, 0.82), true)
	draw_rect(legend_rect, Color(0.44, 0.62, 0.82, 0.42), false, 1.5)
	draw_line(Vector2(legend_rect.position.x + 10, legend_rect.position.y + 10), Vector2(legend_rect.end.x - 10, legend_rect.position.y + 10), Color(0.92, 0.98, 1.0, 0.18), 1.0)
	for i in range(shown_rows):
		var row_text: String = rows[i]
		var y_pos: float = legend_rect.position.y + 22 + i * 22
		var color_chip: Color = Color(0.86, 0.62, 1.0, 0.95)
		if row_text == Loc.tr_text("ui.board_legend_skill_unit"):
			color_chip = Color(1.0, 0.84, 0.22, 0.95)
		elif row_text == Loc.tr_text("ui.board_legend_enemy_attack"):
			color_chip = Color(0.94, 0.28, 0.22, 0.95)
		elif row_text == Loc.tr_text("ui.board_legend_enemy_skill"):
			color_chip = Color(0.74, 0.40, 0.98, 0.95)
		elif row_text == Loc.tr_text("ui.board_legend_enemy_move"):
			color_chip = Color(0.24, 0.76, 1.0, 0.95)
		elif row_text == Loc.tr_text("ui.board_legend_enemy_focus_stack"):
			color_chip = Color(1.0, 0.88, 0.44, 0.95)
		elif row_text.begins_with("技能:"):
			color_chip = Color(1.0, 0.92, 0.38, 0.95)
		draw_circle(Vector2(legend_rect.position.x + 12, y_pos), 4.0, color_chip)
		draw_string(ThemeDB.fallback_font, Vector2(legend_rect.position.x + 24, y_pos + 5), row_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TEXT_LIGHT)


func _build_skill_legend_row(skill_data: Dictionary) -> String:
	var target_type: String = str(skill_data.get("target_type", "tile"))
	var range_value: int = int(skill_data.get("range", 0))
	var filter_text: String = ""
	if target_type == "unit":
		match str(skill_data.get("target_filter", "any")):
			"ally":
				filter_text = "友军"
			"enemy":
				filter_text = "敌军"
			_:
				filter_text = "单位"
	elif target_type == "self":
		filter_text = "自己"
	else:
		filter_text = "地格"
	return "技能:%s｜范围%d" % [filter_text, range_value]


func _build_skill_target_badge_text(skill_data: Dictionary) -> String:
	var target_type: String = str(skill_data.get("target_type", "tile"))
	var range_value: int = int(skill_data.get("range", 0))
	if target_type == "self":
		return "自己"
	if target_type == "unit":
		match str(skill_data.get("target_filter", "any")):
			"ally":
				return "友军 R%d" % range_value
			"enemy":
				return "敌军 R%d" % range_value
			_:
				return "单位 R%d" % range_value
	return "地格 R%d" % range_value


func _get_skill_badge_color(skill_data: Dictionary, selected_unit: BattleUnit) -> Color:
	var target_type: String = str(skill_data.get("target_type", "tile"))
	if target_type == "self":
		return Color(0.54, 0.98, 0.78, 0.98)
	if target_type == "unit":
		var target_filter: String = str(skill_data.get("target_filter", "any"))
		if target_filter == "ally":
			return Color(0.44, 0.80, 1.0, 0.98)
		if target_filter == "enemy":
			return Color(1.0, 0.84, 0.22, 0.98)
		return Color(0.90, 0.86, 0.58, 0.98)
	return Color(0.86, 0.62, 1.0, 0.98)


func _draw_skill_header_badge(cell: Vector2i, text: String, color: Color) -> void:
	_draw_hover_badge(cell, text, color)


func _draw_hover_badge(cell: Vector2i, text: String, color: Color) -> void:
	var badge_y: float = max(2.0, cell.y * CELL_SIZE - 10.0)
	var badge_rect: Rect2 = Rect2(Vector2(cell.x * CELL_SIZE + 6, badge_y), Vector2(CELL_SIZE - 12, 14))
	draw_rect(badge_rect, Color(0.04, 0.07, 0.11, 0.78), true)
	draw_string(ThemeDB.fallback_font, badge_rect.position + Vector2(4, 11), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


func _draw_symbol_chip(chip_rect: Rect2, chip_kind: String, chip_color: Color) -> void:
	draw_rect(chip_rect, Color(0.04, 0.07, 0.11, 0.78), true)
	draw_rect(chip_rect, Color(chip_color.r, chip_color.g, chip_color.b, 0.28), false, 1.0)
	var icon_rect: Rect2 = chip_rect.grow(-3)
	match chip_kind:
		"wall":
			_draw_wall_marker(icon_rect, chip_color)
		"exit":
			_draw_arrow_marker(icon_rect.get_center(), chip_color, 7.0)
		"core":
			_draw_diamond(icon_rect.get_center(), 6.0, chip_color)
			draw_circle(icon_rect.get_center(), 2.0, Color(0.08, 0.06, 0.02, 0.94))
		"barricade":
			_draw_barricade_marker(icon_rect, chip_color)
		"fire":
			_draw_flame_marker(icon_rect, chip_color)
		"arc":
			_draw_lightning_marker(icon_rect, chip_color)
		"pollution":
			_draw_pollution_marker(icon_rect, chip_color)


func _draw_hover_focus(battle_controller: BattleController, hovered_cell: Vector2i, hovered_unit: BattleUnit) -> void:
	if not is_inside(hovered_cell):
		return
	var focus_rect: Rect2 = Rect2(Vector2(hovered_cell.x * CELL_SIZE + 2, hovered_cell.y * CELL_SIZE + 2), Vector2(CELL_SIZE - 4, CELL_SIZE - 4))
	var focus_color: Color = HOVER_FRIENDLY
	if hovered_unit != null and is_instance_valid(hovered_unit):
		focus_color = HOVER_FRIENDLY if hovered_unit.get_faction() == battle_controller.get_current_player_faction() else HOVER_HOSTILE
	elif battle_controller.input_controller != null and battle_controller.input_controller.selected_unit != null and is_instance_valid(battle_controller.input_controller.selected_unit):
		focus_color = Color(1.0, 0.90, 0.30, 0.86)
	_draw_corner_frame(focus_rect, Color(focus_color.r, focus_color.g, focus_color.b, 0.82), 2.0, 10.0)


func _draw_corner_frame(rect: Rect2, color: Color, thickness: float = 2.0, arm: float = 10.0) -> void:
	var tl: Vector2 = rect.position
	var tr: Vector2 = Vector2(rect.end.x, rect.position.y)
	var bl: Vector2 = Vector2(rect.position.x, rect.end.y)
	var br: Vector2 = rect.end
	draw_line(tl, tl + Vector2(arm, 0), color, thickness)
	draw_line(tl, tl + Vector2(0, arm), color, thickness)
	draw_line(tr, tr + Vector2(-arm, 0), color, thickness)
	draw_line(tr, tr + Vector2(0, arm), color, thickness)
	draw_line(bl, bl + Vector2(arm, 0), color, thickness)
	draw_line(bl, bl + Vector2(0, -arm), color, thickness)
	draw_line(br, br + Vector2(-arm, 0), color, thickness)
	draw_line(br, br + Vector2(0, -arm), color, thickness)


func _draw_diamond(center: Vector2, radius: float, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array([
		center + Vector2(0, -radius),
		center + Vector2(radius, 0),
		center + Vector2(0, radius),
		center + Vector2(-radius, 0)
	])
	draw_colored_polygon(points, color)


func _draw_arrow_marker(center: Vector2, color: Color, size: float = 8.0) -> void:
	draw_line(center + Vector2(-size, 0), center + Vector2(size * 0.25, 0), color, 2.4)
	draw_line(center + Vector2(size * 0.25, 0), center + Vector2(-size * 0.15, -size * 0.45), color, 2.4)
	draw_line(center + Vector2(size * 0.25, 0), center + Vector2(-size * 0.15, size * 0.45), color, 2.4)


func _draw_target_reticle(rect: Rect2, color: Color) -> void:
	var center: Vector2 = rect.get_center()
	draw_circle(center, 6.0, Color(color.r, color.g, color.b, 0.16))
	draw_arc(center, 6.0, 0.0, TAU, 24, color, 1.8)
	draw_line(center + Vector2(-9, 0), center + Vector2(-3, 0), color, 1.8)
	draw_line(center + Vector2(9, 0), center + Vector2(3, 0), color, 1.8)
	draw_line(center + Vector2(0, -9), center + Vector2(0, -3), color, 1.8)
	draw_line(center + Vector2(0, 9), center + Vector2(0, 3), color, 1.8)


func _draw_move_cell_marker(rect: Rect2, color: Color) -> void:
	var center: Vector2 = rect.get_center()
	draw_circle(center, 4.0, color)
	draw_circle(center, 8.0, Color(color.r, color.g, color.b, 0.18))


func _draw_invalid_action_marker(rect: Rect2, color: Color) -> void:
	var center: Vector2 = rect.get_center()
	draw_arc(center, 8.0, 0.0, TAU, 20, Color(color.r, color.g, color.b, 0.42), 1.4)
	draw_line(rect.position, rect.end, color, 2.2)
	draw_line(Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), color, 2.2)


func _draw_barricade_marker(rect: Rect2, color: Color) -> void:
	for step in range(3):
		var y: float = rect.position.y + 2.0 + step * 4.0
		draw_line(Vector2(rect.position.x + 1, y), Vector2(rect.end.x - 1, y), color, 1.8)


func _draw_wall_marker(rect: Rect2, color: Color) -> void:
	var top_left: Vector2 = rect.position + Vector2(1, 1)
	var top_right: Vector2 = Vector2(rect.end.x - 1, rect.position.y + 1)
	var bottom_left: Vector2 = Vector2(rect.position.x + 1, rect.end.y - 1)
	var bottom_right: Vector2 = rect.end - Vector2(1, 1)
	draw_line(top_left, top_right, color, 1.8)
	draw_line(top_right, bottom_right, color, 1.8)
	draw_line(bottom_right, bottom_left, color, 1.8)
	draw_line(bottom_left, top_left, color, 1.8)
	draw_line(top_left + Vector2(2, 2), bottom_right - Vector2(2, 2), Color(color.r, color.g, color.b, 0.72), 1.4)


func _draw_flame_marker(rect: Rect2, color: Color) -> void:
	var center: Vector2 = rect.get_center()
	_draw_diamond(center + Vector2(0, 1), 5.0, Color(color.r, color.g, color.b, 0.34))
	draw_line(center + Vector2(-2, 5), center + Vector2(0, -4), color, 2.0)
	draw_line(center + Vector2(0, -4), center + Vector2(3, 3), color, 2.0)


func _draw_lightning_marker(rect: Rect2, color: Color) -> void:
	var center: Vector2 = rect.get_center()
	draw_line(center + Vector2(-3, -5), center + Vector2(1, -1), color, 2.0)
	draw_line(center + Vector2(1, -1), center + Vector2(-1, 2), color, 2.0)
	draw_line(center + Vector2(-1, 2), center + Vector2(4, 5), color, 2.0)


func _draw_pollution_marker(rect: Rect2, color: Color) -> void:
	var center: Vector2 = rect.get_center()
	draw_circle(center + Vector2(-3, 1), 3.0, Color(color.r, color.g, color.b, 0.76))
	draw_circle(center + Vector2(2, -2), 2.3, color)
	draw_circle(center + Vector2(5, 3), 1.6, Color(1.0, 0.98, 0.78, 0.92))


func _is_valid_skill_hover_cell(battle_controller: BattleController, selected_unit: BattleUnit, selected_skill: Dictionary, cell: Vector2i, range_value: int) -> bool:
	if get_distance(selected_unit.grid_pos, cell) > range_value:
		return false
	var target_type: String = str(selected_skill.get("target_type", "tile"))
	if target_type == "self":
		return cell == selected_unit.grid_pos
	if target_type != "unit":
		return true
	var occupant: BattleUnit = battle_controller.get_unit_at_cell(cell)
	if occupant == null or not is_instance_valid(occupant):
		return false
	var target_filter: String = str(selected_skill.get("target_filter", "any"))
	if target_filter == "ally":
		return occupant.get_faction() == selected_unit.get_faction()
	if target_filter == "enemy":
		return occupant.get_faction() != selected_unit.get_faction() and occupant.get_faction() != "neutral"
	return true


func _draw_tutorial_markers(battle_controller: BattleController) -> void:
	if battle_controller == null:
		return
	if tutorial_target_cell is Vector2i:
		var cell: Vector2i = tutorial_target_cell as Vector2i
		if is_inside(cell):
			_draw_tutorial_cell_marker(cell, tutorial_target_cell_style)
	if tutorial_target_unit_id.is_empty():
		return
	for unit in battle_controller.units:
		if not is_instance_valid(unit):
			continue
		if unit.get_id() != tutorial_target_unit_id:
			continue
		_draw_tutorial_unit_marker(unit.grid_pos, tutorial_target_unit_style)
		break


func _draw_tutorial_cell_marker(cell: Vector2i, style: String) -> void:
	var marker_rect: Rect2 = Rect2(Vector2(cell.x * CELL_SIZE + 6, cell.y * CELL_SIZE + 6), Vector2(CELL_SIZE - 12, CELL_SIZE - 12))
	match style:
		"enemy_focus":
			draw_rect(marker_rect, Color(0.98, 0.34, 0.24, 0.16), true)
			_draw_corner_frame(marker_rect, Color(1.0, 0.46, 0.34, 0.98), 3.0, 12.0)
			_draw_target_reticle(marker_rect.grow(-8), Color(1.0, 0.62, 0.48, 0.98))
			_draw_hover_badge(cell, _get_tutorial_badge_text("target"), Color(1.0, 0.66, 0.54, 0.98))
		"ally_focus":
			draw_rect(marker_rect, Color(0.34, 0.82, 1.0, 0.14), true)
			_draw_corner_frame(marker_rect, Color(0.64, 0.92, 1.0, 0.98), 3.0, 12.0)
			_draw_diamond(marker_rect.get_center(), 7.0, Color(0.88, 0.98, 1.0, 0.96))
			_draw_hover_badge(cell, _get_tutorial_badge_text("ally"), Color(0.76, 0.96, 1.0, 0.98))
		_:
			draw_rect(marker_rect, Color(1.0, 0.88, 0.24, 0.16), true)
			_draw_corner_frame(marker_rect, Color(1.0, 0.90, 0.22, 0.98), 3.0, 12.0)
			_draw_move_cell_marker(marker_rect.grow(-10), Color(1.0, 0.96, 0.72, 0.98))
			_draw_arrow_marker(marker_rect.get_center() + Vector2(0, -1), Color(1.0, 0.96, 0.72, 0.98), 9.0)
			_draw_hover_badge(cell, _get_tutorial_badge_text("destination"), Color(1.0, 0.94, 0.70, 0.98))


func _draw_tutorial_unit_marker(cell: Vector2i, style: String) -> void:
	var unit_rect: Rect2 = Rect2(Vector2(cell.x * CELL_SIZE + 2, cell.y * CELL_SIZE + 2), Vector2(CELL_SIZE - 4, CELL_SIZE - 4))
	match style:
		"enemy_focus":
			draw_rect(unit_rect, Color(0.98, 0.30, 0.22, 0.10), true)
			_draw_corner_frame(unit_rect, Color(1.0, 0.52, 0.40, 0.98), 4.0, 14.0)
			_draw_target_reticle(unit_rect.grow(-10), Color(1.0, 0.72, 0.58, 0.98))
			_draw_symbol_chip(Rect2(unit_rect.position + Vector2(4, 4), Vector2(18, 18)), "core", Color(1.0, 0.70, 0.54, 0.98))
		_:
			draw_rect(unit_rect, Color(0.36, 0.84, 1.0, 0.10), true)
			_draw_corner_frame(unit_rect, Color(0.70, 0.94, 1.0, 0.98), 4.0, 14.0)
			_draw_diamond(unit_rect.get_center(), 7.0, Color(0.92, 0.98, 1.0, 0.96))
			_draw_symbol_chip(Rect2(unit_rect.position + Vector2(4, 4), Vector2(18, 18)), "exit", Color(0.82, 0.98, 1.0, 0.98))


func _get_tutorial_badge_text(kind: String) -> String:
	match kind:
		"ally":
			return "ALLY" if Loc.current_locale == "en" else "友军"
		"target":
			return "TARGET" if Loc.current_locale == "en" else "目标"
		_:
			return "MOVE" if Loc.current_locale == "en" else "落点"
