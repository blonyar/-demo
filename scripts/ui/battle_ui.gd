extends Control
class_name BattleUI


signal end_turn_requested
signal undo_requested
signal redo_requested
signal restart_requested
signal back_to_menu_requested
signal next_stage_requested
signal skill_selected(skill_id: String)

const MAX_SKILL_BUTTONS: int = 6

@onready var phase_label: Label = $TopBar/HeaderMargin/HeaderVBox/PhaseLabel
@onready var turn_label: Label = $TopBar/HeaderMargin/HeaderVBox/TurnLabel
@onready var objective_label: Label = $TopBar/HeaderMargin/HeaderVBox/ObjectiveLabel
@onready var top_bar: Panel = $TopBar
@onready var inspect_panel: Panel = $InspectPanel
@onready var inspect_title_label: Label = $InspectPanel/UnitInfoPanel/InspectTitleLabel
@onready var unit_name_label: Label = $InspectPanel/UnitInfoPanel/UnitNameLabel
@onready var hp_label: Label = $InspectPanel/UnitInfoPanel/HpLabel
@onready var status_label: Label = $InspectPanel/UnitInfoPanel/StatusLabel
@onready var tactical_label: Label = $InspectPanel/UnitInfoPanel/TacticalLabel
@onready var intent_label: Label = $InspectPanel/UnitInfoPanel/IntentLabel
@onready var skill_section_label: Label = $InspectPanel/UnitInfoPanel/SkillSectionLabel
@onready var skill_list_label: Label = $InspectPanel/UnitInfoPanel/SkillListLabel
@onready var selected_skill_label: Label = $InspectPanel/UnitInfoPanel/SelectedSkillLabel
@onready var message_label: Label = $InfoPanel/InfoMargin/InfoVBox/MessageLabel
@onready var help_label: Label = $InfoPanel/InfoMargin/InfoVBox/HelpLabel
@onready var info_panel: Panel = $InfoPanel
@onready var skill_buttons_container: VBoxContainer = $InspectPanel/UnitInfoPanel/SkillButtons
@onready var action_panel: Panel = $ActionPanel
@onready var end_turn_button: Button = $ActionPanel/ActionMargin/Buttons/EndTurnButton
@onready var undo_button: Button = $ActionPanel/ActionMargin/Buttons/HistoryRow/UndoButton
@onready var redo_button: Button = $ActionPanel/ActionMargin/Buttons/HistoryRow/RedoButton
@onready var pause_menu: Panel = $PauseMenu
@onready var pause_title_label: Label = $PauseMenu/VBoxContainer/PauseTitleLabel
@onready var resume_button: Button = $PauseMenu/VBoxContainer/ResumeButton
@onready var pause_restart_button: Button = $PauseMenu/VBoxContainer/PauseRestartButton
@onready var pause_back_button: Button = $PauseMenu/VBoxContainer/PauseBackButton
@onready var result_overlay: ColorRect = $ResultOverlay
@onready var result_title_label: Label = $ResultOverlay/ResultPanel/VBoxContainer/ResultTitleLabel
@onready var result_message_label: Label = $ResultOverlay/ResultPanel/VBoxContainer/ResultMessageLabel
@onready var result_score_label: Label = $ResultOverlay/ResultPanel/VBoxContainer/ResultScoreLabel
@onready var result_retry_button: Button = $ResultOverlay/ResultPanel/VBoxContainer/ResultButtons/ResultRetryButton
@onready var result_next_button: Button = $ResultOverlay/ResultPanel/VBoxContainer/ResultButtons/ResultNextButton
@onready var result_menu_button: Button = $ResultOverlay/ResultPanel/VBoxContainer/ResultButtons/ResultMenuButton

var current_skill_ids: Array = []
var _current_phase: String = "day"
var _selected_skill_id: String = ""
var _default_help_text: String = ""

var move_cells: Array[Vector2i] = []
var _result_locked: bool = false
var _inspected_unit: BattleUnit = null
var _skill_buttons: Array[Button] = []


func _ready() -> void:
	end_turn_button.pressed.connect(func() -> void: emit_signal("end_turn_requested"))
	undo_button.pressed.connect(func() -> void: emit_signal("undo_requested"))
	redo_button.pressed.connect(func() -> void: emit_signal("redo_requested"))
	_setup_skill_buttons()
	resume_button.pressed.connect(close_pause_menu)
	pause_restart_button.pressed.connect(func() -> void: emit_signal("restart_requested"))
	pause_back_button.pressed.connect(func() -> void: emit_signal("back_to_menu_requested"))
	result_retry_button.pressed.connect(func() -> void: emit_signal("restart_requested"))
	result_next_button.pressed.connect(func() -> void: emit_signal("next_stage_requested"))
	result_menu_button.pressed.connect(func() -> void: emit_signal("back_to_menu_requested"))
	pause_menu.visible = false
	result_overlay.visible = false
	inspect_panel.visible = false
	skill_section_label.visible = false
	selected_skill_label.visible = false
	set_skill_buttons([])
	_apply_localized_static_texts()
	_apply_phase_visuals()


func set_phase(phase_name: String) -> void:
	_current_phase = phase_name
	phase_label.text = Loc.tr_text("ui.phase_day") if phase_name == "day" else Loc.tr_text("ui.phase_night")
	phase_label.visible = true
	_apply_phase_visuals()


func set_turn_text(turn_number: int, side: String, objective_text: String = "") -> void:
	var side_text: String = Loc.tr_text("ui.side_human") if side == "human" else Loc.tr_text("ui.side_mutant")
	var phase_text: String = Loc.tr_text("ui.phase_day") if _current_phase == "day" else Loc.tr_text("ui.phase_night")
	turn_label.text = "%s · %s" % [phase_text, Loc.tr_text("ui.turn_line") % [turn_number, side_text]]


func set_objective_text(text: String) -> void:
	objective_label.text = text


func show_selected_unit(unit: BattleUnit, battle_controller: BattleController = null) -> void:
	_inspected_unit = unit
	inspect_panel.visible = true
	inspect_title_label.text = Loc.tr_text("ui.inspect_title_selected")
	unit_name_label.text = Loc.get_unit_name(unit.unit_data)
	hp_label.text = Loc.tr_text("ui.hp_line") % [unit.current_hp, unit.move_points_remaining, unit.get_move(), unit.action_points, unit.max_action_points]
	status_label.text = "%s\n%s" % [_build_status_text(unit), _build_tile_text(unit, battle_controller)]
	tactical_label.text = _build_tactical_text(unit, battle_controller)
	intent_label.text = _build_intent_text(unit, battle_controller)
	skill_section_label.visible = true
	selected_skill_label.text = _build_selected_skill_display({})
	selected_skill_label.visible = true
	help_label.text = Loc.tr_text("ui.help_skill_pick")
	help_label.visible = true


func refresh_unit_panel(unit: BattleUnit, battle_controller: BattleController = null) -> void:
	if unit == null or not is_instance_valid(unit):
		_inspected_unit = null
		inspect_panel.visible = false
		inspect_title_label.text = Loc.tr_text("ui.inspect_title_selected")
		unit_name_label.text = ""
		hp_label.text = ""
		status_label.text = ""
		tactical_label.text = ""
		intent_label.text = ""
		skill_section_label.visible = false
		_selected_skill_id = ""
		selected_skill_label.visible = false
		skill_list_label.text = ""
		set_skill_buttons([])
		return
	show_selected_unit(unit, battle_controller)


func show_skill_list(skill_ids: Array, unit: BattleUnit = null, config_loader: ConfigLoader = null) -> void:
	current_skill_ids = skill_ids.duplicate()
	skill_section_label.visible = not skill_ids.is_empty()
	skill_list_label.text = ""
	set_skill_buttons(current_skill_ids, unit, config_loader)
	help_label.text = Loc.tr_text("ui.help_skill_pick") if not skill_ids.is_empty() else ""
	help_label.visible = not skill_ids.is_empty()


func show_selected_skill(skill_data: Dictionary) -> void:
	_selected_skill_id = str(skill_data.get("id", ""))
	selected_skill_label.text = _build_selected_skill_display(skill_data)
	selected_skill_label.visible = true
	help_label.text = _build_skill_targeting_help(skill_data)
	help_label.visible = true
	_refresh_skill_button_selection()


func show_target_unit(unit: BattleUnit, battle_controller: BattleController = null) -> void:
	_inspected_unit = unit
	inspect_panel.visible = true
	inspect_title_label.text = Loc.tr_text("ui.inspect_title_hover")
	var extra: String = ""
	if unit.statuses.has("status_infection_stack"):
		extra = Loc.tr_text("ui.target_infection") % unit.statuses["status_infection_stack"].get("value", 0)
	unit_name_label.text = Loc.get_unit_name(unit.unit_data)
	hp_label.text = "HP: %d%s" % [unit.current_hp, extra]
	status_label.text = "%s\n%s" % [_build_status_text(unit), _build_tile_text(unit, battle_controller)]
	tactical_label.text = _build_tactical_text(unit, battle_controller)
	intent_label.text = _build_intent_text(unit, battle_controller)
	skill_section_label.visible = false
	_selected_skill_id = ""
	selected_skill_label.text = "%s\n%s" % [Loc.tr_text("ui.target_danger") % _build_threat_text(unit, battle_controller), _build_threat_stack_text(unit, battle_controller)]
	selected_skill_label.visible = true
	skill_list_label.text = ""
	set_skill_buttons([])
	help_label.text = Loc.tr_text("ui.help_enemy_intent")
	help_label.visible = true


func clear_selection_info() -> void:
	inspect_panel.visible = false
	unit_name_label.text = ""
	hp_label.text = ""
	status_label.text = ""
	tactical_label.text = ""
	intent_label.text = ""
	selected_skill_label.text = ""
	selected_skill_label.visible = false
	skill_list_label.text = ""
	skill_section_label.visible = false
	_selected_skill_id = ""
	current_skill_ids.clear()
	inspect_title_label.text = Loc.tr_text("ui.inspect_title_selected")
	set_skill_buttons([])
	_restore_default_help_text()


func clear_messages() -> void:
	message_label.text = ""
	_result_locked = false
	result_overlay.visible = false
	_default_help_text = ""
	help_label.text = ""
	help_label.visible = false


func show_move_cells(cells: Array[Vector2i]) -> void:
	move_cells = cells


func show_result(victory: bool, message: String, score_text: String = "", has_next_stage: bool = false) -> void:
	_result_locked = true
	result_overlay.visible = true
	result_title_label.text = Loc.tr_text("ui.result_victory") if victory else Loc.tr_text("ui.result_defeat")
	result_message_label.text = message
	result_score_label.text = Loc.tr_text("ui.result_score") % score_text
	result_score_label.visible = not score_text.is_empty()
	result_next_button.visible = victory and has_next_stage
	message_label.text = ("胜利：" if victory else "失败：") + message
	result_title_label.modulate = Color(0.88, 1.0, 0.82, 1.0) if victory else Color(1.0, 0.80, 0.78, 1.0)
	set_help_text(Loc.tr_text("ui.result_help"), true)


func set_message(text: String) -> void:
	message_label.text = text


func get_message_text() -> String:
	return message_label.text


func set_help_text(text: String, persist_as_default: bool = false) -> void:
	var trimmed_text: String = text.strip_edges()
	if persist_as_default:
		_default_help_text = trimmed_text
	help_label.text = trimmed_text
	help_label.visible = not trimmed_text.is_empty()


func clear_default_help_text() -> void:
	_default_help_text = ""
	help_label.text = ""
	help_label.visible = false


func set_undo_enabled(value: bool) -> void:
	undo_button.disabled = not value


func set_redo_enabled(value: bool) -> void:
	redo_button.disabled = not value


func set_skill_buttons(skill_ids: Array, unit: BattleUnit = null, config_loader: ConfigLoader = null) -> void:
	for i in range(_skill_buttons.size()):
		var button: Button = _skill_buttons[i]
		if i < skill_ids.size():
			var skill_id: String = str(skill_ids[i])
			var skill_name: String = Loc.tr_text("skill.%s" % skill_id, skill_id)
			var ap_cost: int = 1
			var skill_text: String = "%d. %s" % [i + 1, skill_name]
			button.visible = true
			button.disabled = false
			if config_loader != null:
				var skill_data: Dictionary = config_loader.load_skill(skill_id)
				ap_cost = max(1, int(skill_data.get("action_point_cost", 1)))
				skill_text = "%s [%dAP]" % [skill_text, ap_cost]
				if unit != null and not unit.has_action_points_for(skill_data):
					button.disabled = true
			button.set_meta("skill_ap_cost", ap_cost)
			button.text = skill_text
		else:
			button.visible = false
			button.disabled = true
			button.text = ""
			button.remove_meta("skill_ap_cost")
	_refresh_skill_button_selection()


func toggle_pause_menu() -> void:
	pause_menu.visible = not pause_menu.visible


func close_pause_menu() -> void:
	pause_menu.visible = false


func is_pause_menu_open() -> bool:
	return pause_menu.visible


func _emit_skill_by_index(index: int) -> void:
	if index < 0 or index >= current_skill_ids.size():
		return
	emit_signal("skill_selected", str(current_skill_ids[index]))


func _setup_skill_buttons() -> void:
	_skill_buttons.clear()
	for child in skill_buttons_container.get_children():
		if child is Button:
			var button: Button = child as Button
			var skill_index: int = _skill_buttons.size()
			button.pressed.connect(func() -> void: _emit_skill_by_index(skill_index))
			_skill_buttons.append(button)
	while _skill_buttons.size() < MAX_SKILL_BUTTONS:
		var template_button: Button = _skill_buttons[0].duplicate() as Button
		template_button.name = "SkillButton%d" % (_skill_buttons.size() + 1)
		template_button.text = ""
		template_button.visible = false
		template_button.disabled = true
		skill_buttons_container.add_child(template_button)
		var new_index: int = _skill_buttons.size()
		template_button.pressed.connect(func() -> void: _emit_skill_by_index(new_index))
		_skill_buttons.append(template_button)


func _refresh_skill_button_selection() -> void:
	for i in range(_skill_buttons.size()):
		var button: Button = _skill_buttons[i]
		if not button.visible:
			button.modulate = Color(1, 1, 1, 1)
			button.scale = Vector2.ONE
			continue
		var is_selected: bool = i < current_skill_ids.size() and str(current_skill_ids[i]) == _selected_skill_id and not _selected_skill_id.is_empty()
		button.modulate = Color(1.0, 0.84, 0.28, 1.0) if is_selected else Color(0.94, 0.97, 1.0, 1)
		button.scale = Vector2(1.02, 1.02) if is_selected else Vector2.ONE
		if i < current_skill_ids.size():
			var skill_name: String = Loc.tr_text("skill.%s" % str(current_skill_ids[i]), str(current_skill_ids[i]))
			var ap_cost: int = int(button.get_meta("skill_ap_cost", 1))
			var skill_label: String = "%d. %s [%dAP]" % [i + 1, skill_name, ap_cost]
			button.text = Loc.tr_text("ui.skill_selected_badge") % ("%s [%dAP]" % [skill_name, ap_cost]) if is_selected else skill_label


func is_result_locked() -> bool:
	return _result_locked


func _build_status_text(unit: BattleUnit) -> String:
	if unit.statuses.is_empty():
		return Loc.tr_text("ui.status_none")
	var lines: Array[String] = []
	for status_id in unit.statuses.keys():
		var info: Dictionary = unit.statuses[status_id]
		lines.append(Loc.tr_text("ui.status_format") % [Loc.get_status_name(str(status_id)), info.get("value", 0), info.get("duration", 0)])
	return "\n".join(lines)


func _build_tactical_text(unit: BattleUnit, battle_controller: BattleController) -> String:
	var faction_text: String = Loc.tr_text("ui.side_human")
	match unit.get_faction():
		"mutant":
			faction_text = Loc.tr_text("ui.side_mutant")
		"neutral":
			faction_text = Loc.get_unit_name(unit.unit_data)
	var cover_text: String = Loc.tr_text("ui.cover_none")
	if battle_controller != null and battle_controller.board_controller != null:
		var enemy_faction: String = "mutant" if unit.get_faction() != "mutant" else "human"
		var cover_level: int = 0
		for other_unit in battle_controller.get_units_by_faction(enemy_faction):
			if not is_instance_valid(other_unit):
				continue
			cover_level = max(cover_level, battle_controller.board_controller.get_cover_level(other_unit.grid_pos, unit.grid_pos))
		if cover_level == 1:
			cover_text = Loc.tr_text("ui.cover_half")
		elif cover_level >= 2:
			cover_text = Loc.tr_text("ui.cover_full")
	var infection_value: int = 0
	if unit.statuses.has("status_infection_stack"):
		infection_value = int(unit.statuses["status_infection_stack"].get("value", 0))
	var combo_hint: String = _build_combo_hint_text(unit.grid_pos, battle_controller)
	return "%s\n%s\n%s" % [Loc.tr_text("ui.inspect_tactical") % [faction_text, cover_text, infection_value], Loc.tr_text("ui.inspect_role") % _build_role_hint_text(unit), Loc.tr_text("ui.inspect_combo") % combo_hint]


func _build_intent_text(unit: BattleUnit, battle_controller: BattleController) -> String:
	if battle_controller == null:
		return Loc.tr_text("ui.inspect_intent") % Loc.tr_text("ui.intent_panel_none")
	for intent in battle_controller.enemy_intents.values():
		var target_cell_variant: Variant = intent.get("target_cell", null)
		if target_cell_variant == null:
			continue
		var target_cell: Vector2i = target_cell_variant as Vector2i
		if target_cell != unit.grid_pos:
			continue
		var intent_type: String = str(intent.get("type", "wait"))
		var intent_text: String = Loc.tr_text("ui.intent_panel_none")
		match intent_type:
			"attack":
				intent_text = Loc.tr_text("ui.intent_panel_attack")
			"skill":
				intent_text = Loc.tr_text("ui.intent_panel_skill")
			"move":
				intent_text = Loc.tr_text("ui.intent_panel_move")
		return Loc.tr_text("ui.inspect_intent") % intent_text
	return Loc.tr_text("ui.inspect_intent") % Loc.tr_text("ui.intent_panel_none")


func _build_threat_text(unit: BattleUnit, battle_controller: BattleController) -> String:
	if battle_controller == null:
		return Loc.tr_text("ui.intent_none")
	var incoming: Array[String] = []
	for intent in battle_controller.enemy_intents.values():
		var target_cell_variant: Variant = intent.get("target_cell", null)
		if target_cell_variant == null:
			continue
		var target_cell: Vector2i = target_cell_variant as Vector2i
		if target_cell != unit.grid_pos:
			continue
		match str(intent.get("type", "wait")):
			"attack":
				incoming.append(Loc.tr_text("ui.intent_attack_short"))
			"skill":
				incoming.append(Loc.tr_text("ui.intent_skill_short"))
			"move":
				incoming.append(Loc.tr_text("ui.intent_move_short"))
	if incoming.is_empty():
		return Loc.tr_text("ui.intent_none")
	return ", ".join(incoming)


func _build_skill_summary(skill_data: Dictionary) -> String:
	var parts: Array[String] = []
	parts.append(Loc.tr_text("ui.skill_range") % int(skill_data.get("range", 1)))
	var target_type: String = str(skill_data.get("target_type", "tile"))
	parts.append(Loc.tr_text("ui.skill_target") % Loc.tr_text("ui.target_type_%s" % target_type, target_type))
	if int(skill_data.get("damage", 0)) > 0:
		parts.append(Loc.tr_text("ui.skill_damage") % int(skill_data.get("damage", 0)))
	if int(skill_data.get("push", 0)) > 0:
		parts.append(Loc.tr_text("ui.skill_push") % int(skill_data.get("push", 0)))
	var apply_status: Array = skill_data.get("apply_status", [])
	if not apply_status.is_empty():
		var first_status: Dictionary = apply_status[0]
		parts.append(Loc.tr_text("ui.skill_apply_status") % Loc.get_status_name(str(first_status.get("status_id", ""))))
	var spawn_terrain: Array = skill_data.get("spawn_terrain", [])
	if not spawn_terrain.is_empty():
		var first_terrain: Dictionary = spawn_terrain[0]
		parts.append("%s:%s" % [Loc.tr_text("ui.skill_spawn_terrain"), Loc.get_terrain_name(str(first_terrain.get("terrain_id", "")))])
	return " | ".join(parts)


func _build_selected_skill_display(skill_data: Dictionary) -> String:
	if skill_data.is_empty():
		return "%s\n%s" % [Loc.tr_text("ui.skill_none"), Loc.tr_text("ui.inspect_skill_hint") % Loc.tr_text("ui.inspect_skill_hint_none")]
	var skill_name: String = Loc.get_skill_name(skill_data)
	return "%s\n%s\n%s\n%s" % [Loc.tr_text("ui.skill_current") % skill_name, _build_skill_summary(skill_data), Loc.tr_text("ui.inspect_skill_hint") % (Loc.tr_text("ui.inspect_skill_hint_active") % skill_name), Loc.tr_text("ui.inspect_skill_combo_tip") % _build_skill_combo_tip(str(skill_data.get("id", "")))]


func _build_tile_text(unit: BattleUnit, battle_controller: BattleController) -> String:
	if battle_controller == null or unit == null:
		return Loc.tr_text("ui.inspect_tile") % Loc.get_terrain_name("terrain_floor")
	if battle_controller.terrain_manager != null:
		var terrain: Dictionary = battle_controller.terrain_manager.get_terrain_at(unit.grid_pos)
		if not terrain.is_empty():
			return Loc.tr_text("ui.inspect_tile") % Loc.get_terrain_name(str(terrain.get("terrain_id", "")))
	return Loc.tr_text("ui.inspect_tile") % Loc.get_terrain_name(str(battle_controller.board_controller.get_tile_id(unit.grid_pos)))


func _build_combo_hint_text(cell: Vector2i, battle_controller: BattleController) -> String:
	if battle_controller == null or battle_controller.terrain_manager == null:
		return Loc.tr_text("ui.inspect_combo_none")
	var unit: BattleUnit = battle_controller.get_unit_at_cell(cell)
	if unit != null and is_instance_valid(unit):
		if unit.statuses.has("status_tactical_mark"):
			return Loc.tr_text("ui.inspect_combo_tactical_mark")
		if unit.statuses.has("status_hunt_mark"):
			return Loc.tr_text("ui.inspect_combo_hunt_mark")
	var terrain: Dictionary = battle_controller.terrain_manager.get_terrain_at(cell)
	var terrain_id: String = str(terrain.get("terrain_id", ""))
	match terrain_id:
		"terrain_electric_trap":
			return Loc.tr_text("ui.inspect_combo_electric_trap")
		"terrain_fire_zone":
			return Loc.tr_text("ui.inspect_combo_fire_zone")
		"terrain_barricade":
			return Loc.tr_text("ui.inspect_combo_barricade")
		"terrain_pollution":
			return Loc.tr_text("ui.inspect_combo_pollution")
	return Loc.tr_text("ui.inspect_combo_none")


func _build_threat_stack_text(unit: BattleUnit, battle_controller: BattleController) -> String:
	if battle_controller == null:
		return Loc.tr_text("ui.threat_stack") % 0
	var count: int = 0
	for intent in battle_controller.enemy_intents.values():
		var target_cell_variant: Variant = intent.get("target_cell", null)
		if target_cell_variant == null:
			continue
		var target_cell: Vector2i = target_cell_variant as Vector2i
		if target_cell == unit.grid_pos:
			count += 1
	return Loc.tr_text("ui.threat_stack") % count


func _build_skill_targeting_help(skill_data: Dictionary) -> String:
	var target_type: String = str(skill_data.get("target_type", "tile"))
	if target_type == "unit":
		return Loc.tr_text("ui.help_skill_target_unit")
	return Loc.tr_text("ui.help_skill_target_tile")


func _build_skill_combo_tip(skill_id: String) -> String:
	match skill_id:
		"skill_human_overwatch":
			return Loc.tr_text("ui.skill_combo_overwatch")
		"skill_hero_day_mark_target":
			return Loc.tr_text("ui.skill_combo_mark")
		"skill_hero_day_command_move":
			return Loc.tr_text("ui.skill_combo_command_move")
		"skill_hero_day_hold_line":
			return Loc.tr_text("ui.skill_combo_hold_line")
		"skill_human_shield_bash":
			return Loc.tr_text("ui.skill_combo_shield_bash")
		"skill_human_barricade":
			return Loc.tr_text("ui.skill_combo_barricade")
		"skill_human_electric_trap":
			return Loc.tr_text("ui.skill_combo_electric_trap")
		"skill_mutant_spore_spit":
			return Loc.tr_text("ui.skill_combo_spore")
		"skill_hero_night_hunt_mark":
			return Loc.tr_text("ui.skill_combo_hunt_mark")
		"skill_hero_night_rend_dash":
			return Loc.tr_text("ui.skill_combo_rend_dash")
		"skill_mutant_pounce":
			return Loc.tr_text("ui.skill_combo_pounce")
		_:
			return Loc.tr_text("ui.skill_combo_general")


func _build_role_hint_text(unit: BattleUnit) -> String:
	if unit == null or not is_instance_valid(unit):
		return Loc.tr_text("ui.role_general")
	match unit.get_id():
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


func _apply_localized_static_texts() -> void:
	end_turn_button.text = Loc.tr_text("ui.end_turn")
	undo_button.text = Loc.tr_text("ui.undo")
	redo_button.text = Loc.tr_text("ui.redo")
	pause_title_label.text = Loc.tr_text("ui.pause_title")
	resume_button.text = Loc.tr_text("ui.pause_resume")
	pause_restart_button.text = Loc.tr_text("ui.pause_restart")
	pause_back_button.text = Loc.tr_text("ui.pause_back")
	result_title_label.text = Loc.tr_text("ui.result_panel_title")
	result_retry_button.text = Loc.tr_text("ui.result_retry")
	result_next_button.text = Loc.tr_text("ui.result_next")
	result_menu_button.text = Loc.tr_text("ui.result_menu")
	inspect_title_label.text = Loc.tr_text("ui.inspect_title_selected")


func _apply_phase_visuals() -> void:
	if _current_phase == "day":
		phase_label.modulate = Color(0.98, 0.88, 0.56, 1.0)
		turn_label.modulate = Color(0.98, 0.98, 1.0, 1.0)
		objective_label.modulate = Color(0.84, 0.92, 0.98, 1.0)
		top_bar.modulate = Color(1.0, 1.0, 1.0, 1.0)
		info_panel.modulate = Color(0.98, 0.99, 1.0, 1.0)
		action_panel.modulate = Color(0.98, 0.99, 1.0, 1.0)
		end_turn_button.modulate = Color(0.92, 0.98, 1.0, 1.0)
	else:
		phase_label.modulate = Color(0.74, 0.92, 0.72, 1.0)
		turn_label.modulate = Color(0.94, 1.0, 0.94, 1.0)
		objective_label.modulate = Color(0.78, 0.96, 0.82, 1.0)
		top_bar.modulate = Color(0.96, 1.0, 0.96, 1.0)
		info_panel.modulate = Color(0.94, 1.0, 0.94, 1.0)
		action_panel.modulate = Color(0.94, 1.0, 0.94, 1.0)
		end_turn_button.modulate = Color(0.86, 1.0, 0.88, 1.0)


func _restore_default_help_text() -> void:
	help_label.text = _default_help_text
	help_label.visible = not _default_help_text.is_empty()
