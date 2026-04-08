extends Node
class_name TerrainManager


@onready var battle_controller: BattleController = get_parent()


var active_terrain: Dictionary = {}


func get_display_color(terrain_id: String) -> Color:
	match terrain_id:
		"terrain_pollution":
			return Color(0.34, 0.62, 0.20, 0.60)
		"terrain_fire_zone":
			return Color(0.93, 0.41, 0.20, 0.60)
		"terrain_electric_trap":
			return Color(0.25, 0.74, 0.92, 0.60)
		"terrain_barricade":
			return Color(0.52, 0.36, 0.18, 0.70)
		"terrain_exit_point":
			return Color(0.90, 0.84, 0.36, 0.65)
		_:
			return Color(1, 1, 1, 0.0)


func spawn_terrain(cell: Vector2i, terrain_id: String, duration: int, source_unit: BattleUnit = null, extra_data: Dictionary = {}) -> void:
	var terrain_data: Dictionary = _load_terrain_definition(terrain_id)
	if terrain_data.is_empty():
		return
	var resolved_duration: int = duration if duration > 0 else int(terrain_data.get("duration", 1))
	var terrain_state: Dictionary = {
		"terrain_id": terrain_id,
		"duration": resolved_duration,
		"source_unit_id": _get_source_unit_id(source_unit),
		"source_faction": "" if source_unit == null or not is_instance_valid(source_unit) else source_unit.get_faction(),
		"effect_data": terrain_data.get("effect_data", {}).duplicate(true)
	}
	for key in extra_data.keys():
		terrain_state[key] = extra_data[key]
	active_terrain[cell] = terrain_state
	if battle_controller != null and battle_controller.board_controller != null:
		battle_controller.board_controller.queue_redraw()


func remove_terrain(cell: Vector2i) -> void:
	active_terrain.erase(cell)
	if battle_controller != null and battle_controller.board_controller != null:
		battle_controller.board_controller.queue_redraw()


func get_terrain_at(cell: Vector2i) -> Dictionary:
	return active_terrain.get(cell, {})


func is_blocking(cell: Vector2i) -> bool:
	var terrain: Dictionary = get_terrain_at(cell)
	if terrain.is_empty():
		return false
	var terrain_data: Dictionary = _load_terrain_definition(str(terrain.get("terrain_id", "")))
	if terrain_data.is_empty():
		return false
	return not bool(terrain_data.get("walkable", true))


func apply_on_enter(unit: BattleUnit, cell: Vector2i, infection_system: InfectionSystem, status_manager: StatusManager, move_context: Dictionary = {}) -> Dictionary:
	if unit == null or not is_instance_valid(unit):
		return {}
	if not active_terrain.has(cell):
		return {}

	var terrain_state: Dictionary = active_terrain[cell]
	var terrain_id: String = str(terrain_state.get("terrain_id", ""))
	var terrain_data: Dictionary = _load_terrain_definition(terrain_id)
	var triggers: Array = terrain_state.get("effect_data", {}).get("on_enter", terrain_data.get("effect_data", {}).get("on_enter", []))
	var results: Dictionary = {
		"terrain_id": terrain_id,
		"triggered": false,
		"damage": 0,
		"statuses_added": [],
		"infection_added": 0,
		"notes": []
	}
	for trigger_variant in triggers:
		var trigger: Dictionary = trigger_variant
		if not _trigger_matches_unit(trigger, unit, status_manager):
			continue
		results["triggered"] = true
		_apply_trigger_effects(trigger, unit, infection_system, status_manager, results)
		if bool(trigger.get("consume_on_trigger", false)):
			remove_terrain(cell)
			break
	if bool(results.get("triggered", false)):
		RuntimeLog.write_log("terrain", "apply on enter", {
			"unit": unit.get_id(),
			"terrain_id": terrain_id,
			"cell": [cell.x, cell.y],
			"movement_type": str(move_context.get("movement_type", "move")),
			"forced": bool(move_context.get("forced", false)),
			"damage": int(results.get("damage", 0)),
			"infection_added": int(results.get("infection_added", 0)),
			"statuses_added": results.get("statuses_added", [])
		})
	return results


func tick_terrains() -> void:
	var to_remove: Array[Vector2i] = []
	for cell in active_terrain.keys():
		active_terrain[cell]["duration"] -= 1
		if active_terrain[cell]["duration"] <= 0:
			to_remove.append(cell)
	for cell in to_remove:
		active_terrain.erase(cell)
	if not to_remove.is_empty() and battle_controller != null and battle_controller.board_controller != null:
		battle_controller.board_controller.queue_redraw()


func _load_terrain_definition(terrain_id: String) -> Dictionary:
	if terrain_id.is_empty() or battle_controller == null or battle_controller.config_loader == null:
		return {}
	return battle_controller.config_loader.load_terrain(terrain_id)


func _get_source_unit_id(source_unit: BattleUnit) -> String:
	if source_unit == null or not is_instance_valid(source_unit):
		return ""
	return source_unit.get_id()


func _trigger_matches_unit(trigger: Dictionary, unit: BattleUnit, status_manager: StatusManager) -> bool:
	var allowed_factions: Array = trigger.get("target_factions", [])
	if not allowed_factions.is_empty() and not allowed_factions.has(unit.get_faction()):
		return false
	var excluded_factions: Array = trigger.get("exclude_factions", [])
	if excluded_factions.has(unit.get_faction()):
		return false
	var required_statuses: Array = trigger.get("required_statuses", [])
	for status_id_variant in required_statuses:
		var status_id: String = str(status_id_variant)
		if status_id.is_empty() or not status_manager.has_status(unit, status_id):
			return false
	return true


func _apply_trigger_effects(trigger: Dictionary, unit: BattleUnit, infection_system: InfectionSystem, status_manager: StatusManager, results: Dictionary) -> void:
	var damage: int = int(trigger.get("damage", 0))
	if damage > 0:
		unit.take_damage(damage)
		results["damage"] = int(results.get("damage", 0)) + damage
	var infection: int = int(trigger.get("infection", 0))
	if infection > 0:
		infection_system.add_infection(unit, infection)
		results["infection_added"] = int(results.get("infection_added", 0)) + infection
	for status_entry_variant in trigger.get("apply_status", []):
		var status_entry: Dictionary = status_entry_variant
		var status_id: String = str(status_entry.get("status_id", ""))
		if status_id.is_empty():
			continue
		var value: int = int(status_entry.get("value", 1))
		var duration: int = int(status_entry.get("duration", 1))
		status_manager.add_status(unit, status_id, value, duration)
		var added_statuses: Array = results.get("statuses_added", [])
		added_statuses.append(status_id)
		results["statuses_added"] = added_statuses
	for remove_status_variant in trigger.get("remove_status", []):
		var remove_status_id: String = str(remove_status_variant)
		if remove_status_id.is_empty():
			continue
		status_manager.remove_status(unit, remove_status_id)
	var note: String = str(trigger.get("note", ""))
	if not note.is_empty():
		var notes: Array = results.get("notes", [])
		notes.append(note)
		results["notes"] = notes
