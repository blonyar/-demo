extends Node
class_name InfectionSystem


@onready var status_manager: StatusManager = get_parent().get_node("StatusManager")

const MAX_INFECTION_STACK: int = 3


func add_infection(unit: BattleUnit, value: int) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	var current_value: int = status_manager.get_status_value(unit, "status_infection_stack")
	var next_value: int = clamp(current_value + value, 0, MAX_INFECTION_STACK)
	status_manager.set_status_value(unit, "status_infection_stack", next_value, 99)
	if next_value >= MAX_INFECTION_STACK:
		status_manager.set_status_value(unit, "status_critical_infection", 1, 2)
	else:
		status_manager.remove_status(unit, "status_critical_infection")


func get_infection(unit: BattleUnit) -> int:
	return status_manager.get_status_value(unit, "status_infection_stack")


func is_critical_infected(unit: BattleUnit) -> bool:
	return status_manager.has_status(unit, "status_critical_infection")
