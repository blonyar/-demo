extends Node
class_name StatusManager


func add_status(unit: BattleUnit, status_id: String, value: int = 1, duration: int = 1) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	if not unit.statuses.has(status_id):
		unit.statuses[status_id] = {"value": value, "duration": duration}
		return
	unit.statuses[status_id]["value"] += value
	unit.statuses[status_id]["duration"] = max(unit.statuses[status_id].get("duration", 0), duration)


func remove_status(unit: BattleUnit, status_id: String) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	unit.statuses.erase(status_id)


func has_status(unit: BattleUnit, status_id: String) -> bool:
	return unit != null and is_instance_valid(unit) and unit.statuses.has(status_id)


func get_status_value(unit: BattleUnit, status_id: String) -> int:
	if not has_status(unit, status_id):
		return 0
	return unit.statuses[status_id].get("value", 0)


func set_status_value(unit: BattleUnit, status_id: String, value: int, duration: int = 1) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	unit.statuses[status_id] = {"value": value, "duration": duration}


func tick_unit_statuses(unit: BattleUnit) -> void:
	if unit == null or not is_instance_valid(unit):
		return

	var to_remove: Array[String] = []
	for status_id in unit.statuses.keys():
		if status_id == "status_infection_stack":
			continue
		unit.statuses[status_id]["duration"] -= 1
		if unit.statuses[status_id]["duration"] <= 0:
			to_remove.append(status_id)

	for status_id in to_remove:
		unit.statuses.erase(status_id)
