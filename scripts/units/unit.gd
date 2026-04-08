extends Node2D
class_name BattleUnit


var unit_data: Dictionary = {}
var current_hp: int = 1
var grid_pos: Vector2i = Vector2i.ZERO
var has_acted: bool = false
var has_moved: bool = false
var move_points_remaining: int = 0
var statuses: Dictionary = {}

@onready var selection_ring: ColorRect = $SelectionRing
@onready var faction_ring: ColorRect = $FactionRing
@onready var body_sprite: ColorRect = $BodySprite
@onready var hero_badge: ColorRect = $HeroBadge
@onready var name_label: Label = $NameLabel
@onready var hp_label: Label = $HpLabel


func setup(data: Dictionary, spawn_grid_pos: Vector2i) -> void:
	unit_data = data
	current_hp = unit_data.get("max_hp", 1)
	grid_pos = spawn_grid_pos
	has_acted = false
	has_moved = false
	move_points_remaining = get_move()
	statuses.clear()
	_refresh_visuals()


func _refresh_visuals() -> void:
	name_label.text = unit_data.get("name", "")
	hp_label.text = "HP %d" % current_hp
	hero_badge.visible = unit_data.get("is_hero", false)
	selection_ring.visible = false

	var faction: String = get_faction()
	match faction:
		"human":
			body_sprite.color = Color(0.55, 0.71, 0.92, 1.0)
			faction_ring.color = Color(0.19, 0.35, 0.56, 1.0)
		"mutant":
			body_sprite.color = Color(0.55, 0.84, 0.43, 1.0)
			faction_ring.color = Color(0.18, 0.42, 0.16, 1.0)
		_:
			body_sprite.color = Color(0.84, 0.80, 0.72, 1.0)
			faction_ring.color = Color(0.42, 0.38, 0.32, 1.0)


func get_id() -> String:
	return unit_data.get("id", "")


func get_name_text() -> String:
	return unit_data.get("name", "")


func get_faction() -> String:
	return unit_data.get("faction", "neutral")


func get_move() -> int:
	return unit_data.get("move", 0)


func get_attack_data() -> Dictionary:
	return unit_data.get("attack", {})


func get_skills() -> Array:
	return unit_data.get("skills", [])


func is_alive() -> bool:
	return current_hp > 0


func is_hero() -> bool:
	return unit_data.get("is_hero", false)


func can_act() -> bool:
	return is_alive() and not has_acted


func can_move() -> bool:
	return is_alive() and move_points_remaining > 0


func can_take_turn_action() -> bool:
	return is_alive() and (can_move() or can_act())


func reset_turn() -> void:
	has_acted = false
	has_moved = false
	move_points_remaining = get_move()
	if statuses.has("status_slowed_by_net"):
		move_points_remaining = max(1, move_points_remaining - 1)
	modulate = Color(1, 1, 1, 1)


func set_selected(value: bool) -> void:
	selection_ring.visible = value


func set_grid_position(value: Vector2i) -> void:
	grid_pos = value


func mark_acted() -> void:
	has_acted = true
	_update_turn_modulate()


func spend_move_points(cost: int) -> void:
	move_points_remaining = max(0, move_points_remaining - max(cost, 0))
	has_moved = move_points_remaining < get_move()
	_update_turn_modulate()


func _update_turn_modulate() -> void:
	if has_acted and not can_move():
		modulate = Color(0.75, 0.75, 0.75, 1.0)
	else:
		modulate = Color(1, 1, 1, 1)


func take_damage(value: int) -> void:
	current_hp = max(current_hp - value, 0)
	hp_label.text = "HP %d" % current_hp
	if current_hp <= 0:
		die()


func heal(value: int) -> void:
	current_hp = min(current_hp + value, unit_data.get("max_hp", current_hp))
	hp_label.text = "HP %d" % current_hp


func die() -> void:
	queue_free()
