extends Node2D
class_name BattleUnit

const DAMAGE_TEXT_COLOR: Color = Color(1.0, 0.46, 0.42, 1.0)
const HEAL_TEXT_COLOR: Color = Color(0.64, 1.0, 0.72, 1.0)
const STATUS_TEXT_COLOR: Color = Color(0.92, 0.90, 0.54, 1.0)
const MOVE_PIP_FILLED: Color = Color(0.48, 0.84, 1.0, 0.98)
const MOVE_PIP_EMPTY: Color = Color(0.16, 0.22, 0.30, 0.74)
const ACTION_PIP_FILLED: Color = Color(1.0, 0.82, 0.34, 0.98)
const ACTION_PIP_EMPTY: Color = Color(0.20, 0.16, 0.08, 0.74)


var unit_data: Dictionary = {}
var current_hp: int = 1
var grid_pos: Vector2i = Vector2i.ZERO
var action_points: int = 0
var max_action_points: int = 0
var has_moved: bool = false
var move_points_remaining: int = 0
var statuses: Dictionary = {}
var _is_hovered: bool = false
var _is_selected: bool = false
var _tutorial_focus_style: String = ""
var _impact_tween: Tween = null
var _attack_tween: Tween = null
var _selection_tween: Tween = null

@onready var shadow_rect: ColorRect = $Shadow
@onready var selection_ring: ColorRect = $SelectionRing
@onready var faction_ring: ColorRect = $FactionRing
@onready var base_plate: ColorRect = $BasePlate
@onready var role_pip_left: ColorRect = $RolePipLeft
@onready var role_pip_right: ColorRect = $RolePipRight
@onready var body_sprite: ColorRect = $BodySprite
@onready var accent_bar: ColorRect = $AccentBar
@onready var head_sprite: ColorRect = $HeadSprite
@onready var role_badge: ColorRect = $RoleBadge
@onready var role_glyph: Label = $RoleGlyph
@onready var role_text_label: Label = $RoleTextLabel
@onready var hero_badge: ColorRect = $HeroBadge
@onready var hero_glyph: Label = $HeroGlyph
@onready var icon_badge: ColorRect = $IconBadge
@onready var icon_label: Label = $IconLabel
@onready var move_pips_root: Node2D = $MovePips
@onready var move_pip_1: ColorRect = $MovePips/MovePip1
@onready var move_pip_2: ColorRect = $MovePips/MovePip2
@onready var move_pip_3: ColorRect = $MovePips/MovePip3
@onready var move_pip_4: ColorRect = $MovePips/MovePip4
@onready var action_pips_root: Node2D = $ActionPips
@onready var action_pip_1: ColorRect = $ActionPips/ActionPip1
@onready var action_pip_2: ColorRect = $ActionPips/ActionPip2
@onready var name_label: Label = $NameLabel
@onready var hp_label: Label = $HpLabel


func setup(data: Dictionary, spawn_grid_pos: Vector2i) -> void:
	unit_data = data
	current_hp = unit_data.get("max_hp", 1)
	grid_pos = spawn_grid_pos
	has_moved = false
	move_points_remaining = get_move()
	max_action_points = get_max_action_points()
	action_points = max_action_points
	statuses.clear()
	_refresh_visuals()


func _refresh_visuals() -> void:
	name_label.text = _build_faction_tag()
	hp_label.text = "HP %d" % current_hp
	role_text_label.text = _build_unit_tag()
	icon_label.text = _build_identity_icon()
	hero_badge.visible = unit_data.get("is_hero", false)
	hero_glyph.visible = hero_badge.visible
	selection_ring.visible = false

	var faction: String = get_faction()
	var profile: Dictionary = _get_visual_profile()
	var outline_color: Color = Color(0.10, 0.14, 0.20, 1.0)
	match faction:
		"human":
			body_sprite.color = Color(0.62, 0.76, 0.94, 1.0)
			head_sprite.color = Color(0.88, 0.94, 1.0, 1.0)
			faction_ring.color = Color(0.18, 0.48, 0.84, 1.0)
			base_plate.color = Color(0.10, 0.19, 0.31, 0.96)
			accent_bar.color = Color(0.95, 0.98, 1.0, 0.98)
			role_badge.color = Color(0.08, 0.21, 0.42, 1.0)
			icon_badge.color = Color(0.06, 0.28, 0.54, 0.98)
			role_glyph.modulate = Color(0.94, 0.98, 1.0, 1.0)
			icon_label.modulate = Color(0.98, 1.0, 1.0, 1.0)
			role_text_label.modulate = Color(0.92, 0.97, 1.0, 1.0)
			role_pip_left.color = Color(0.86, 0.94, 1.0, 0.98)
			role_pip_right.color = Color(0.86, 0.94, 1.0, 0.98)
		"mutant":
			body_sprite.color = Color(0.46, 0.84, 0.44, 1.0)
			head_sprite.color = Color(0.82, 0.98, 0.62, 1.0)
			faction_ring.color = Color(0.74, 0.22, 0.16, 1.0)
			base_plate.color = Color(0.27, 0.11, 0.09, 0.98)
			accent_bar.color = Color(0.98, 0.72, 0.44, 0.98)
			role_badge.color = Color(0.40, 0.09, 0.10, 1.0)
			icon_badge.color = Color(0.58, 0.10, 0.08, 0.98)
			role_glyph.modulate = Color(1.0, 0.93, 0.84, 1.0)
			icon_label.modulate = Color(1.0, 0.93, 0.80, 1.0)
			role_text_label.modulate = Color(1.0, 0.90, 0.82, 1.0)
			role_pip_left.color = Color(1.0, 0.74, 0.50, 0.98)
			role_pip_right.color = Color(1.0, 0.74, 0.50, 0.98)
		_:
			body_sprite.color = Color(0.78, 0.74, 0.67, 1.0)
			head_sprite.color = Color(0.95, 0.91, 0.82, 1.0)
			faction_ring.color = Color(0.42, 0.36, 0.30, 0.96)
			base_plate.color = Color(0.28, 0.22, 0.18, 0.94)
			accent_bar.color = Color(1.0, 0.94, 0.78, 0.88)
			role_badge.color = Color(0.28, 0.20, 0.12, 0.96)
			icon_badge.color = Color(0.34, 0.24, 0.12, 0.96)
			role_glyph.modulate = Color(1.0, 0.94, 0.86, 1.0)
			icon_label.modulate = Color(1.0, 0.96, 0.88, 1.0)
			role_text_label.modulate = Color(1.0, 0.94, 0.86, 1.0)
			role_pip_left.color = Color(1.0, 0.92, 0.76, 0.78)
			role_pip_right.color = Color(1.0, 0.92, 0.76, 0.78)
	var shadow_alpha: float = 0.28 if faction == "mutant" else 0.22
	selection_ring.color = profile.get("selection_color", Color(1.0, 0.90, 0.30, 0.18))
	shadow_rect.color = Color(0.0, 0.0, 0.0, shadow_alpha)
	role_glyph.text = _build_identity_icon()
	role_glyph.add_theme_color_override("font_outline_color", outline_color)
	role_glyph.add_theme_constant_override("outline_size", 4)
	icon_label.add_theme_color_override("font_outline_color", outline_color)
	icon_label.add_theme_constant_override("outline_size", 4)
	role_text_label.add_theme_color_override("font_outline_color", outline_color)
	role_text_label.add_theme_constant_override("outline_size", 3)
	name_label.add_theme_color_override("font_outline_color", outline_color)
	name_label.add_theme_constant_override("outline_size", 3)
	hp_label.add_theme_color_override("font_outline_color", outline_color)
	hp_label.add_theme_constant_override("outline_size", 3)
	hero_glyph.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.84, 0.92))
	hero_glyph.add_theme_constant_override("outline_size", 2)
	_apply_shape_profile(profile)
	if is_hero():
		hero_badge.color = Color(1.0, 0.82, 0.30, 1.0)
		hero_glyph.modulate = outline_color
		hero_badge.scale = Vector2.ONE
	else:
		hero_badge.color = Color(0.98, 0.80, 0.32, 0.0)
		hero_glyph.modulate = Color(1, 1, 1, 0)
	name_label.modulate = _get_faction_label_color(faction)
	hp_label.modulate = Color(1.0, 0.96, 0.82, 1.0) if faction != "mutant" else Color(0.92, 1.0, 0.84, 1.0)
	_refresh_focus_ring_visuals()
	_refresh_world_label_visibility()
	_refresh_resource_pips()


func get_id() -> String:
	return unit_data.get("id", "")


func get_name_text() -> String:
	return unit_data.get("name", "")


func get_role_hint_text() -> String:
	match get_id():
		"unit_human_shield":
			return Loc.tr_text("ui.role_human_shield")
		"unit_human_archer":
			return Loc.tr_text("ui.role_human_archer")
		"unit_hero_day_commander":
			return Loc.tr_text("ui.role_day_commander")
		"unit_human_engineer":
			return Loc.tr_text("ui.role_human_engineer")
		"unit_hero_night_alpha":
			return Loc.tr_text("ui.role_night_alpha")
		"unit_mutant_broodmother":
			return Loc.tr_text("ui.role_mutant_broodmother")
		"unit_mutant_leaper":
			return Loc.tr_text("ui.role_mutant_leaper")
		"unit_mutant_basic", "unit_mutant_basic_day01":
			return Loc.tr_text("ui.role_mutant_basic")
		"unit_human_guard_npc":
			return Loc.tr_text("ui.role_human_guard")
		"unit_villager":
			return Loc.tr_text("ui.role_villager")
		_:
			return Loc.tr_text("ui.role_general")


func get_identity_display_name() -> String:
	return "%s %s" % [_build_identity_icon(), Loc.get_unit_name(unit_data)]


func get_identity_role_text() -> String:
	return "%s %s" % [_build_identity_icon(), get_role_hint_text()]


func get_identity_code() -> String:
	return _build_unit_tag()


func set_tutorial_focus(style: String = "") -> void:
	_tutorial_focus_style = style.strip_edges()
	_refresh_focus_ring_visuals()
	_refresh_world_label_visibility()


func get_faction() -> String:
	return unit_data.get("faction", "neutral")


func get_move() -> int:
	return unit_data.get("move", 0)


func get_attack_data() -> Dictionary:
	return unit_data.get("attack", {})


func get_skills() -> Array:
	return unit_data.get("skills", [])


func get_max_action_points() -> int:
	return int(unit_data.get("action_points", 2))


func get_skill_cost(skill_data: Dictionary) -> int:
	if skill_data.is_empty():
		return 0
	return max(1, int(skill_data.get("action_point_cost", 1)))


func get_attack_cost() -> int:
	return max(1, max_action_points)


func is_alive() -> bool:
	return current_hp > 0


func is_hero() -> bool:
	return unit_data.get("is_hero", false)


func can_act() -> bool:
	return is_alive() and action_points > 0


func can_move() -> bool:
	return is_alive() and move_points_remaining > 0


func can_take_turn_action() -> bool:
	return is_alive() and (can_move() or can_act())


func has_action_points_for(skill_data: Dictionary) -> bool:
	return action_points >= get_skill_cost(skill_data)


func has_action_points_for_attack() -> bool:
	return action_points >= get_attack_cost()


func reset_turn() -> void:
	has_moved = false
	move_points_remaining = get_move()
	max_action_points = get_max_action_points()
	action_points = max_action_points
	if statuses.has("status_slowed_by_net"):
		move_points_remaining = max(1, move_points_remaining - 1)
	modulate = Color(1, 1, 1, 1)
	_refresh_resource_pips()


func set_selected(value: bool) -> void:
	_is_selected = value
	_refresh_focus_ring_visuals()
	_refresh_world_label_visibility()


func set_hovered(value: bool) -> void:
	_is_hovered = value
	_refresh_world_label_visibility()


func set_grid_position(value: Vector2i) -> void:
	_cancel_attack_feedback()
	grid_pos = value


func play_movement_path(world_points: Array[Vector2], step_duration: float = 0.09) -> Tween:
	if world_points.is_empty():
		return null
	_cancel_attack_feedback()
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	for world_point in world_points:
		tween.tween_property(self, "position", world_point, step_duration)
	return tween


func mark_acted() -> void:
	action_points = 0
	_update_turn_modulate()
	_play_action_commit_feedback()


func spend_action_points(cost: int) -> void:
	action_points = max(0, action_points - max(cost, 0))
	_update_turn_modulate()


func restore_action_points(value: int) -> void:
	action_points = min(max_action_points, action_points + max(value, 0))
	_update_turn_modulate()


func spend_move_points(cost: int) -> void:
	move_points_remaining = max(0, move_points_remaining - max(cost, 0))
	has_moved = move_points_remaining < get_move()
	_update_turn_modulate()


func _update_turn_modulate() -> void:
	if action_points <= 0 and not can_move():
		modulate = Color(0.75, 0.75, 0.75, 1.0)
	else:
		modulate = Color(1, 1, 1, 1)
	_refresh_focus_ring_visuals()
	_refresh_resource_pips()


func take_damage(value: int) -> void:
	if value <= 0:
		return
	current_hp = max(current_hp - value, 0)
	hp_label.text = "HP %d" % current_hp
	_refresh_world_label_visibility()
	_show_feedback_text("-%d" % value, DAMAGE_TEXT_COLOR)
	_play_damage_feedback()
	if current_hp <= 0:
		die()


func heal(value: int) -> void:
	if value <= 0:
		return
	current_hp = min(current_hp + value, unit_data.get("max_hp", current_hp))
	hp_label.text = "HP %d" % current_hp
	_refresh_world_label_visibility()
	_show_feedback_text("+%d" % value, HEAL_TEXT_COLOR)
	_play_heal_feedback()


func die() -> void:
	if _impact_tween != null and is_instance_valid(_impact_tween):
		_impact_tween.kill()
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(self, "scale", Vector2(0.72, 0.72), 0.12)
	tween.parallel().tween_property(self, "modulate", Color(1.0, 0.54, 0.50, 0.0), 0.12)
	tween.finished.connect(queue_free, CONNECT_ONE_SHOT)


func play_attack_feedback(target_world_pos: Vector2) -> void:
	_cancel_attack_feedback()
	var origin: Vector2 = position
	var direction: Vector2 = (target_world_pos - position).normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	_attack_tween = create_tween()
	_attack_tween.set_trans(Tween.TRANS_SINE)
	_attack_tween.set_ease(Tween.EASE_OUT)
	_attack_tween.tween_property(self, "position", origin + direction * 10.0, 0.055)
	_attack_tween.tween_property(self, "position", origin, 0.085)


func show_status_feedback(text: String, color: Color = STATUS_TEXT_COLOR) -> void:
	_show_feedback_text(text, color)


func _get_visual_profile() -> Dictionary:
	var unit_id: String = get_id()
	var faction: String = get_faction()
	var profile: Dictionary = {
		"glyph": "●",
		"body_size": Vector2(28, 26),
		"body_offset": Vector2(0, 7),
		"head_size": Vector2(16, 16),
		"head_offset": Vector2(0, -12),
		"base_size": Vector2(40, 12),
		"accent_size": Vector2(36, 6),
		"accent_offset": Vector2(0, 7),
		"badge_width": 38.0,
		"selection_color": Color(1.0, 0.90, 0.30, 0.22)
	}
	if unit_id.contains("shield"):
		profile.merge({
			"glyph": "■",
			"body_size": Vector2(30, 30),
			"head_offset": Vector2(-2, -12),
			"accent_size": Vector2(40, 8),
			"badge_width": 42.0
		}, true)
	elif unit_id.contains("archer"):
		profile.merge({
			"glyph": "▲",
			"body_size": Vector2(22, 28),
			"head_offset": Vector2(2, -14),
			"accent_size": Vector2(22, 5),
			"badge_width": 36.0
		}, true)
	elif unit_id.contains("engineer"):
		profile.merge({
			"glyph": "▣",
			"body_size": Vector2(26, 24),
			"accent_size": Vector2(30, 6),
			"badge_width": 40.0
		}, true)
	elif unit_id.contains("commander"):
		profile.merge({
			"glyph": "◆",
			"body_size": Vector2(30, 28),
			"head_size": Vector2(18, 18),
			"accent_size": Vector2(38, 6),
			"badge_width": 42.0,
			"selection_color": Color(1.0, 0.84, 0.42, 0.26)
		}, true)
	elif unit_id.contains("villager"):
		profile.merge({
			"glyph": "●",
			"body_size": Vector2(20, 22),
			"head_size": Vector2(14, 14),
			"base_size": Vector2(34, 10),
			"accent_size": Vector2(20, 4),
			"badge_width": 34.0,
			"selection_color": Color(1.0, 0.92, 0.50, 0.18)
		}, true)
	elif unit_id.contains("broodmother"):
		profile.merge({
			"glyph": "⬣",
			"body_size": Vector2(34, 30),
			"head_size": Vector2(20, 16),
			"body_offset": Vector2(0, 9),
			"base_size": Vector2(44, 14),
			"accent_size": Vector2(42, 8),
			"badge_width": 46.0,
			"selection_color": Color(1.0, 0.74, 0.44, 0.22)
		}, true)
	elif unit_id.contains("leaper"):
		profile.merge({
			"glyph": "◇",
			"body_size": Vector2(24, 30),
			"body_offset": Vector2(0, 5),
			"head_offset": Vector2(0, -15),
			"accent_size": Vector2(28, 5),
			"badge_width": 38.0,
			"selection_color": Color(1.0, 0.72, 0.42, 0.22)
		}, true)
	elif unit_id.contains("basic"):
		profile.merge({
			"glyph": "✕",
			"body_size": Vector2(24, 24),
			"head_size": Vector2(14, 14),
			"accent_size": Vector2(26, 5),
			"badge_width": 36.0,
			"selection_color": Color(1.0, 0.72, 0.42, 0.20)
		}, true)
	elif unit_id.contains("alpha"):
		profile.merge({
			"glyph": "⬢",
			"body_size": Vector2(32, 30),
			"head_size": Vector2(18, 18),
			"base_size": Vector2(42, 14),
			"accent_size": Vector2(38, 7),
			"badge_width": 42.0,
			"selection_color": Color(1.0, 0.76, 0.44, 0.24)
		}, true)
	if faction == "mutant" and not unit_id.contains("villager"):
		var mutated_head_offset: Vector2 = profile.get("head_offset", Vector2.ZERO)
		profile["head_offset"] = Vector2(mutated_head_offset.x, mutated_head_offset.y - 1)
	return profile


func _apply_shape_profile(profile: Dictionary) -> void:
	var body_size: Vector2 = profile.get("body_size", Vector2(28, 26))
	var body_offset: Vector2 = profile.get("body_offset", Vector2(0, 7))
	body_sprite.offset_left = body_offset.x - body_size.x * 0.5
	body_sprite.offset_top = body_offset.y - body_size.y * 0.5
	body_sprite.offset_right = body_offset.x + body_size.x * 0.5
	body_sprite.offset_bottom = body_offset.y + body_size.y * 0.5

	var head_size: Vector2 = profile.get("head_size", Vector2(16, 16))
	var head_offset: Vector2 = profile.get("head_offset", Vector2(0, -12))
	head_sprite.offset_left = head_offset.x - head_size.x * 0.5
	head_sprite.offset_top = head_offset.y - head_size.y * 0.5
	head_sprite.offset_right = head_offset.x + head_size.x * 0.5
	head_sprite.offset_bottom = head_offset.y + head_size.y * 0.5

	var base_size: Vector2 = profile.get("base_size", Vector2(40, 12))
	base_plate.offset_left = -base_size.x * 0.5
	base_plate.offset_top = 20.0 - base_size.y * 0.5
	base_plate.offset_right = base_size.x * 0.5
	base_plate.offset_bottom = 20.0 + base_size.y * 0.5

	var accent_size: Vector2 = profile.get("accent_size", Vector2(36, 6))
	var accent_offset: Vector2 = profile.get("accent_offset", Vector2(0, 7))
	accent_bar.offset_left = accent_offset.x - accent_size.x * 0.5
	accent_bar.offset_top = accent_offset.y - accent_size.y * 0.5
	accent_bar.offset_right = accent_offset.x + accent_size.x * 0.5
	accent_bar.offset_bottom = accent_offset.y + accent_size.y * 0.5

	var badge_width: float = float(profile.get("badge_width", 24.0))
	var badge_height: float = 20.0
	var badge_top: float = -36.0
	icon_badge.offset_left = -badge_width * 0.5 - 24.0
	icon_badge.offset_top = badge_top + 2.0
	icon_badge.offset_right = -badge_width * 0.5 - 2.0
	icon_badge.offset_bottom = badge_top + 24.0
	icon_label.offset_left = icon_badge.offset_left
	icon_label.offset_top = icon_badge.offset_top - 1.0
	icon_label.offset_right = icon_badge.offset_right
	icon_label.offset_bottom = icon_badge.offset_bottom + 1.0
	role_badge.offset_left = -badge_width * 0.5
	role_badge.offset_top = badge_top
	role_badge.offset_right = badge_width * 0.5
	role_badge.offset_bottom = badge_top + badge_height
	role_glyph.offset_left = -badge_width * 0.5 + 2.0
	role_glyph.offset_top = badge_top - 1.0
	role_glyph.offset_right = role_glyph.offset_left + 18.0
	role_glyph.offset_bottom = badge_top + badge_height + 1.0
	role_text_label.offset_left = role_glyph.offset_right - 1.0
	role_text_label.offset_top = badge_top + 1.0
	role_text_label.offset_right = badge_width * 0.5 - 2.0
	role_text_label.offset_bottom = badge_top + badge_height - 1.0

	role_pip_left.visible = get_faction() != "neutral"
	role_pip_right.visible = get_faction() != "neutral"
	role_pip_left.offset_left = -base_size.x * 0.5 - 8.0
	role_pip_left.offset_right = role_pip_left.offset_left + 10.0
	role_pip_left.offset_top = 0.0
	role_pip_left.offset_bottom = 12.0
	role_pip_right.offset_right = base_size.x * 0.5 + 8.0
	role_pip_right.offset_left = role_pip_right.offset_right - 10.0
	role_pip_right.offset_top = 0.0
	role_pip_right.offset_bottom = 12.0
	move_pips_root.position = Vector2(0, 0)
	action_pips_root.position = Vector2(0, 0)

	var ring_size: float = maxf(base_size.x, body_size.y + 28.0) + 20.0
	faction_ring.offset_left = -ring_size * 0.5
	faction_ring.offset_top = -ring_size * 0.5
	faction_ring.offset_right = ring_size * 0.5
	faction_ring.offset_bottom = ring_size * 0.5
	selection_ring.offset_left = -ring_size * 0.5 - 5.0
	selection_ring.offset_top = -ring_size * 0.5 - 5.0
	selection_ring.offset_right = ring_size * 0.5 + 5.0
	selection_ring.offset_bottom = ring_size * 0.5 + 5.0
	name_label.offset_left = -44.0
	name_label.offset_top = badge_top - 18.0
	name_label.offset_right = 44.0
	name_label.offset_bottom = badge_top - 2.0
	hp_label.offset_left = -32.0
	hp_label.offset_right = 32.0
	hp_label.offset_top = 30.0
	hp_label.offset_bottom = 48.0
	var move_total: int = clampi(get_move(), 0, 4)
	var move_pip_width: float = 6.0
	var move_pip_gap: float = 2.0
	var move_group_width: float = 0.0 if move_total <= 0 else move_total * move_pip_width + (move_total - 1) * move_pip_gap
	var move_group_left: float = -move_group_width * 0.5
	_move_pip_rect(move_pip_1, move_group_left, 12.0, move_pip_width, 4.0)
	_move_pip_rect(move_pip_2, move_group_left + (move_pip_width + move_pip_gap), 12.0, move_pip_width, 4.0)
	_move_pip_rect(move_pip_3, move_group_left + (move_pip_width + move_pip_gap) * 2.0, 12.0, move_pip_width, 4.0)
	_move_pip_rect(move_pip_4, move_group_left + (move_pip_width + move_pip_gap) * 3.0, 12.0, move_pip_width, 4.0)
	_move_pip_rect(action_pip_1, -10.0, 18.0, 8.0, 4.0)
	_move_pip_rect(action_pip_2, 2.0, 18.0, 8.0, 4.0)


func _build_unit_tag() -> String:
	var unit_id: String = get_id()
	if unit_id.contains("commander"):
		return "CMD"
	if unit_id.contains("engineer"):
		return "ENG"
	if unit_id.contains("shield"):
		return "SHD"
	if unit_id.contains("archer"):
		return "ARC"
	if unit_id.contains("alpha"):
		return "ALP"
	if unit_id.contains("broodmother"):
		return "BRD"
	if unit_id.contains("leaper"):
		return "LEP"
	if unit_id.contains("villager"):
		return "VIP"
	if unit_id.contains("basic"):
		return "MUT"
	var localized_name: String = Loc.get_unit_name(unit_data).strip_edges()
	if localized_name.length() <= 4:
		return localized_name
	return localized_name.substr(0, 4)


func _build_identity_icon() -> String:
	var unit_id: String = get_id()
	if unit_id.contains("commander"):
		return "✦"
	if unit_id.contains("shield"):
		return "⛨"
	if unit_id.contains("archer"):
		return "➶"
	if unit_id.contains("engineer"):
		return "⌘"
	if unit_id.contains("guard"):
		return "⛫"
	if unit_id.contains("alpha"):
		return "⬢"
	if unit_id.contains("broodmother"):
		return "✹"
	if unit_id.contains("leaper"):
		return "✕"
	if unit_id.contains("villager"):
		return "◉"
	if unit_id.contains("basic"):
		return "☣"
	return "◆"


func _build_faction_tag() -> String:
	match get_faction():
		"human":
			return "ALLY"
		"mutant":
			return "ENMY"
		_:
			return "NEUT"


func _get_faction_label_color(faction: String) -> Color:
	match faction:
		"human":
			return Color(0.80, 0.92, 1.0, 1.0)
		"mutant":
			return Color(1.0, 0.82, 0.70, 1.0)
		_:
			return Color(1.0, 0.94, 0.82, 1.0)


func _play_damage_feedback() -> void:
	if _impact_tween != null and is_instance_valid(_impact_tween):
		_impact_tween.kill()
	var origin: Vector2 = position
	_impact_tween = create_tween()
	_impact_tween.set_trans(Tween.TRANS_SINE)
	_impact_tween.set_ease(Tween.EASE_OUT)
	_impact_tween.tween_property(self, "position", origin + Vector2(5, -2), 0.04)
	_impact_tween.parallel().tween_property(self, "scale", Vector2(1.08, 0.92), 0.05)
	_impact_tween.parallel().tween_property(self, "modulate", Color(1.0, 0.62, 0.62, 1.0), 0.05)
	_impact_tween.tween_property(self, "position", origin + Vector2(-3, 1), 0.04)
	_impact_tween.parallel().tween_property(self, "scale", Vector2(0.97, 1.03), 0.05)
	_impact_tween.tween_property(self, "position", origin, 0.05)
	_impact_tween.parallel().tween_property(self, "scale", Vector2.ONE, 0.06)
	_impact_tween.parallel().tween_property(self, "modulate", Color(1, 1, 1, 1), 0.06)
	_impact_tween.finished.connect(func() -> void:
		if is_instance_valid(self) and is_alive():
			_update_turn_modulate()
	, CONNECT_ONE_SHOT)


func _play_heal_feedback() -> void:
	if _impact_tween != null and is_instance_valid(_impact_tween):
		_impact_tween.kill()
	_impact_tween = create_tween()
	_impact_tween.set_trans(Tween.TRANS_SINE)
	_impact_tween.set_ease(Tween.EASE_OUT)
	_impact_tween.tween_property(self, "scale", Vector2(1.06, 1.06), 0.08)
	_impact_tween.parallel().tween_property(self, "modulate", Color(0.78, 1.0, 0.80, 1.0), 0.08)
	_impact_tween.tween_property(self, "scale", Vector2.ONE, 0.10)
	_impact_tween.parallel().tween_property(self, "modulate", Color(1, 1, 1, 1), 0.10)
	_impact_tween.finished.connect(func() -> void:
		if is_instance_valid(self) and is_alive():
			_update_turn_modulate()
	, CONNECT_ONE_SHOT)


func _play_action_commit_feedback() -> void:
	if _selection_tween != null and is_instance_valid(_selection_tween):
		_selection_tween.kill()
	_selection_tween = create_tween()
	_selection_tween.set_trans(Tween.TRANS_SINE)
	_selection_tween.set_ease(Tween.EASE_OUT)
	_selection_tween.tween_property(selection_ring, "modulate", Color(1.0, 0.90, 0.36, 1.0), 0.07)
	_selection_tween.tween_property(selection_ring, "modulate", Color(1.0, 1.0, 1.0, 1.0) if selection_ring.visible else Color(1.0, 1.0, 1.0, 0.6), 0.12)


func _show_feedback_text(text: String, color: Color) -> void:
	if text.strip_edges().is_empty():
		return
	var host: Node = get_parent() if get_parent() != null else self
	var label: Label = Label.new()
	host.add_child(label)
	label.top_level = true
	label.z_index = 40
	label.text = text
	label.position = global_position + Vector2(-36, -58)
	label.size = Vector2(72, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.10, 0.92))
	label.add_theme_constant_override("outline_size", 5)
	var tween: Tween = label.create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position", label.position + Vector2(0, -26), 0.42)
	tween.parallel().tween_property(label, "modulate", Color(color.r, color.g, color.b, 0.0), 0.42)
	tween.finished.connect(func() -> void:
		if is_instance_valid(label):
			label.queue_free()
	, CONNECT_ONE_SHOT)


func _refresh_resource_pips() -> void:
	var move_pips: Array[ColorRect] = [move_pip_1, move_pip_2, move_pip_3, move_pip_4]
	var move_total: int = clampi(get_move(), 0, move_pips.size())
	var move_current: int = clampi(move_points_remaining, 0, move_total)
	for index in range(move_pips.size()):
		var pip: ColorRect = move_pips[index]
		var should_show: bool = index < move_total
		pip.visible = should_show
		if should_show:
			pip.color = MOVE_PIP_FILLED if index < move_current else MOVE_PIP_EMPTY
	var action_pips: Array[ColorRect] = [action_pip_1, action_pip_2]
	var action_total: int = clampi(max_action_points, 0, action_pips.size())
	var action_current: int = clampi(action_points, 0, action_total)
	for index in range(action_pips.size()):
		var pip: ColorRect = action_pips[index]
		var should_show: bool = index < action_total
		pip.visible = should_show
		if should_show:
			pip.color = ACTION_PIP_FILLED if index < action_current else ACTION_PIP_EMPTY
	var exhausted_alpha: float = 0.46 if action_points <= 0 and not can_move() else 1.0
	move_pips_root.modulate = Color(1, 1, 1, exhausted_alpha)
	action_pips_root.modulate = Color(1, 1, 1, exhausted_alpha)


func _refresh_focus_ring_visuals() -> void:
	if selection_ring == null:
		return
	selection_ring.visible = _is_selected or not _tutorial_focus_style.is_empty()
	if _is_selected:
		selection_ring.modulate = Color(1.0, 0.98, 0.90, 1.0)
		return
	match _tutorial_focus_style:
		"ally_focus":
			selection_ring.modulate = Color(0.62, 0.92, 1.0, 1.0)
		"enemy_focus":
			selection_ring.modulate = Color(1.0, 0.50, 0.34, 1.0)
		_:
			selection_ring.modulate = Color(1, 1, 1, 0.6)


func _refresh_world_label_visibility() -> void:
	var has_tutorial_focus: bool = not _tutorial_focus_style.is_empty()
	var should_show_name: bool = true
	var should_show_hp: bool = selection_ring.visible or _is_hovered or has_tutorial_focus or get_id().contains("villager") or current_hp < int(unit_data.get("max_hp", current_hp))
	name_label.visible = should_show_name
	hp_label.visible = should_show_hp


func _move_pip_rect(pip: ColorRect, left: float, top: float, width: float, height: float) -> void:
	pip.offset_left = left
	pip.offset_top = top
	pip.offset_right = left + width
	pip.offset_bottom = top + height


func _cancel_attack_feedback() -> void:
	if _attack_tween != null and is_instance_valid(_attack_tween):
		_attack_tween.kill()
	_attack_tween = null
