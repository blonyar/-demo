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
const COLOR_PANEL_FILL: Color = Color(0.08, 0.11, 0.17, 0.96)
const COLOR_PANEL_BORDER: Color = Color(0.34, 0.49, 0.72, 0.82)
const COLOR_ACTION_FILL: Color = Color(0.12, 0.17, 0.26, 0.96)
const COLOR_ACTION_BORDER: Color = Color(0.40, 0.54, 0.72, 0.84)
const COLOR_END_TURN_FILL_DAY: Color = Color(0.24, 0.34, 0.52, 0.96)
const COLOR_END_TURN_FILL_NIGHT: Color = Color(0.14, 0.30, 0.24, 0.96)
const COLOR_END_TURN_BORDER_DAY: Color = Color(0.96, 0.76, 0.38, 0.88)
const COLOR_END_TURN_BORDER_NIGHT: Color = Color(0.70, 0.96, 0.82, 0.86)
const COLOR_SKILL_FILL: Color = Color(0.14, 0.18, 0.28, 0.96)
const COLOR_SKILL_BORDER: Color = Color(0.54, 0.68, 0.88, 0.82)
const COLOR_SKILL_SELECTED_FILL: Color = Color(0.34, 0.26, 0.12, 0.98)
const COLOR_SKILL_SELECTED_BORDER: Color = Color(0.98, 0.84, 0.34, 0.92)
const COLOR_TEXT_BRIGHT: Color = Color(0.95, 0.97, 1.0, 1.0)
const COLOR_TEXT_MUTED: Color = Color(0.78, 0.86, 0.96, 1.0)
const COLOR_TEXT_ACCENT: Color = Color(1.0, 0.92, 0.72, 1.0)

@onready var phase_label: Label = $TopBar/HeaderMargin/HeaderVBox/PhaseRow/PhaseLabel
@onready var turn_label: Label = $TopBar/HeaderMargin/HeaderVBox/PhaseRow/TurnLabel
@onready var objective_title_label: Label = $TopBar/HeaderMargin/HeaderVBox/ObjectiveTitleLabel
@onready var objective_label: Label = $TopBar/HeaderMargin/HeaderVBox/ObjectiveLabel
@onready var objective_detail_label: Label = $TopBar/HeaderMargin/HeaderVBox/ObjectiveDetailLabel
@onready var failure_hint_label: Label = $TopBar/HeaderMargin/HeaderVBox/FailureHintLabel
@onready var top_bar: Panel = $TopBar
@onready var inspect_panel: Panel = $InspectPanel
@onready var inspect_title_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/HeaderCard/HeaderMargin/HeaderVBox/InspectTitleLabel
@onready var unit_name_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/HeaderCard/HeaderMargin/HeaderVBox/UnitNameLabel
@onready var hp_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/HeaderCard/HeaderMargin/HeaderVBox/HpLabel
@onready var state_section_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/StateCard/StateMargin/StateVBox/StateSectionLabel
@onready var tactical_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/StateCard/StateMargin/StateVBox/TacticalLabel
@onready var status_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/StateCard/StateMargin/StateVBox/StatusLabel
@onready var terrain_section_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/TerrainCard/TerrainMargin/TerrainVBox/TerrainSectionLabel
@onready var terrain_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/TerrainCard/TerrainMargin/TerrainVBox/TerrainLabel
@onready var terrain_detail_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/TerrainCard/TerrainMargin/TerrainVBox/TerrainDetailLabel
@onready var threat_section_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/ThreatCard/ThreatMargin/ThreatVBox/ThreatSectionLabel
@onready var intent_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/ThreatCard/ThreatMargin/ThreatVBox/IntentLabel
@onready var threat_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/ThreatCard/ThreatMargin/ThreatVBox/ThreatLabel
@onready var skill_card: Panel = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/SkillCard
@onready var skill_section_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/SkillCard/SkillMargin/SkillVBox/SkillSectionLabel
@onready var selected_skill_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/SkillCard/SkillMargin/SkillVBox/SelectedSkillLabel
@onready var skill_list_label: Label = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/SkillCard/SkillMargin/SkillVBox/SkillListLabel
@onready var context_section_label: Label = $InfoPanel/InfoMargin/InfoRow/ContextCard/ContextMargin/ContextVBox/ContextSectionLabel
@onready var message_label: Label = $InfoPanel/InfoMargin/InfoRow/ContextCard/ContextMargin/ContextVBox/MessageLabel
@onready var guidance_section_label: Label = $InfoPanel/InfoMargin/InfoRow/ContextCard/ContextMargin/ContextVBox/GuidanceSectionLabel
@onready var help_label: Label = $InfoPanel/InfoMargin/InfoRow/ContextCard/ContextMargin/ContextVBox/HelpLabel
@onready var legend_title_label: Label = $InfoPanel/InfoMargin/InfoRow/LegendCard/LegendMargin/LegendVBox/LegendTitleLabel
@onready var legend_label: Label = $InfoPanel/InfoMargin/InfoRow/LegendCard/LegendMargin/LegendVBox/LegendLabel
@onready var rail_label: Label = $InfoPanel/InfoMargin/InfoRow/LegendCard/LegendMargin/LegendVBox/RailLabel
@onready var info_panel: Panel = $InfoPanel
@onready var skill_buttons_container: VBoxContainer = $InspectPanel/InspectMargin/InspectScroll/UnitInfoPanel/SkillCard/SkillMargin/SkillVBox/SkillButtons
@onready var action_panel: Panel = $ActionPanel
@onready var action_section_label: Label = $ActionPanel/ActionMargin/ActionRow/CommandCard/CommandMargin/CommandVBox/ActionSectionLabel
@onready var action_unit_label: Label = $ActionPanel/ActionMargin/ActionRow/CommandCard/CommandMargin/CommandVBox/ActionUnitLabel
@onready var action_state_label: Label = $ActionPanel/ActionMargin/ActionRow/CommandCard/CommandMargin/CommandVBox/ActionStateLabel
@onready var action_hint_label: Label = $ActionPanel/ActionMargin/ActionRow/CommandCard/CommandMargin/CommandVBox/ActionHintLabel
@onready var controls_section_label: Label = $ActionPanel/ActionMargin/ActionRow/ControlsCard/ControlsMargin/Buttons/ControlsSectionLabel
@onready var end_turn_button: Button = $ActionPanel/ActionMargin/ActionRow/ControlsCard/ControlsMargin/Buttons/EndTurnButton
@onready var undo_button: Button = $ActionPanel/ActionMargin/ActionRow/ControlsCard/ControlsMargin/Buttons/HistoryRow/UndoButton
@onready var redo_button: Button = $ActionPanel/ActionMargin/ActionRow/ControlsCard/ControlsMargin/Buttons/HistoryRow/RedoButton
@onready var turn_banner: Panel = $TurnBanner
@onready var turn_banner_title_label: Label = $TurnBanner/BannerMargin/BannerVBox/TurnBannerTitleLabel
@onready var turn_banner_subtitle_label: Label = $TurnBanner/BannerMargin/BannerVBox/TurnBannerSubtitleLabel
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
var _selected_skill_target_type: String = ""
var _default_help_text: String = ""
var _objective_detail_text: String = ""
var _failure_hint_text: String = ""
var _acting_unit: BattleUnit = null

var move_cells: Array[Vector2i] = []
var _result_locked: bool = false
var _inspected_unit: BattleUnit = null
var _skill_buttons: Array[Button] = []
var _preview_active: bool = false
var _default_message_text: String = ""
var _preview_title_text: String = ""
var _preview_message_text: String = ""
var _preview_state_text: String = ""
var _preview_hint_text: String = ""
var _preview_help_text: String = ""
var _preview_legend_text: String = ""
var _preview_rail_text: String = ""
var _has_active_overwatch_coverage: bool = false
var _turn_banner_tween: Tween = null
var _is_player_turn: bool = true
var _tutorial_step_active: bool = false
var _tutorial_action_title: String = ""
var _tutorial_action_state: String = ""
var _tutorial_action_hint: String = ""
var _tutorial_help_text: String = ""
var _tutorial_legend_text: String = ""
var _tutorial_rail_text: String = ""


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
	turn_banner.visible = false
	inspect_panel.visible = false
	skill_card.visible = false
	selected_skill_label.visible = false
	set_skill_buttons([])
	_apply_localized_static_texts()
	_apply_visual_style()
	_apply_phase_visuals()
	_refresh_objective_panel()
	_refresh_legend_strip()
	_refresh_action_summary()


func set_phase(phase_name: String) -> void:
	_current_phase = phase_name
	phase_label.text = Loc.tr_text("ui.phase_day") if phase_name == "day" else Loc.tr_text("ui.phase_night")
	phase_label.visible = true
	_apply_phase_visuals()


func set_turn_text(turn_number: int, side: String, objective_text: String = "", is_player_turn: bool = true) -> void:
	var side_text: String = Loc.tr_text("ui.side_human") if side == "human" else Loc.tr_text("ui.side_mutant")
	turn_label.text = Loc.tr_text("ui.turn_line") % [turn_number, side_text]
	_is_player_turn = is_player_turn
	end_turn_button.disabled = not is_player_turn
	if is_player_turn:
		end_turn_button.text = Loc.tr_text("ui.end_turn")
	else:
		end_turn_button.text = Loc.tr_text("ui.enemy_phase_locked")


func show_turn_banner(turn_number: int, side: String, objective_text: String = "", is_player_turn: bool = true) -> void:
	if result_overlay.visible or is_pause_menu_open():
		return
	if _turn_banner_tween != null and is_instance_valid(_turn_banner_tween):
		_turn_banner_tween.kill()
	turn_banner.visible = true
	turn_banner.position = Vector2(0, 26)
	turn_banner.modulate = Color(1, 1, 1, 0)
	var is_human_side: bool = side == "human"
	turn_banner_title_label.text = Loc.tr_text("ui.turn_banner_human") if is_human_side else Loc.tr_text("ui.turn_banner_mutant")
	var side_text: String = Loc.tr_text("ui.side_human") if is_human_side else Loc.tr_text("ui.side_mutant")
	var suffix: String = ""
	if not objective_text.strip_edges().is_empty():
		suffix = "｜%s" % _compact_hud_text(objective_text, 28)
	turn_banner_subtitle_label.text = Loc.tr_text("ui.turn_banner_turn_line") % [turn_number, side_text, suffix]
	turn_banner_title_label.modulate = Color(1.0, 0.96, 0.82, 1.0) if is_player_turn else Color(0.88, 1.0, 0.88, 1.0)
	turn_banner_subtitle_label.modulate = Color(0.82, 0.92, 1.0, 1.0) if is_player_turn else Color(0.82, 1.0, 0.90, 1.0)
	_turn_banner_tween = create_tween()
	_turn_banner_tween.set_trans(Tween.TRANS_SINE)
	_turn_banner_tween.set_ease(Tween.EASE_OUT)
	_turn_banner_tween.tween_property(turn_banner, "position", Vector2.ZERO, 0.16)
	_turn_banner_tween.parallel().tween_property(turn_banner, "modulate", Color(1, 1, 1, 1), 0.16)
	_turn_banner_tween.tween_interval(0.5)
	_turn_banner_tween.tween_property(turn_banner, "position", Vector2(0, -18), 0.18)
	_turn_banner_tween.parallel().tween_property(turn_banner, "modulate", Color(1, 1, 1, 0), 0.18)
	_turn_banner_tween.finished.connect(func() -> void:
		turn_banner.visible = false
	, CONNECT_ONE_SHOT)


func set_objective_text(text: String) -> void:
	objective_label.text = text
	_refresh_objective_panel()


func set_objective_context(summary_text: String, detail_text: String, failure_text: String) -> void:
	objective_label.text = _compact_hud_text(summary_text.strip_edges(), 32)
	_objective_detail_text = detail_text.strip_edges()
	_failure_hint_text = failure_text.strip_edges()
	_refresh_objective_panel()


func show_selected_unit(unit: BattleUnit, battle_controller: BattleController = null) -> void:
	_clear_transient_preview(false)
	_has_active_overwatch_coverage = _compute_active_overwatch_coverage(battle_controller)
	_inspected_unit = unit
	_acting_unit = unit
	inspect_panel.visible = true
	inspect_title_label.text = Loc.tr_text("ui.inspect_title_selected")
	unit_name_label.text = unit.get_identity_display_name()
	hp_label.text = Loc.tr_text("ui.hp_line") % [unit.current_hp, unit.move_points_remaining, unit.get_move(), unit.action_points, unit.max_action_points]
	status_label.text = _build_status_text(unit)
	tactical_label.text = _build_tactical_text(unit, battle_controller)
	terrain_label.text = _build_tile_text(unit, battle_controller)
	terrain_detail_label.text = _build_terrain_detail_text(unit.grid_pos, battle_controller)
	intent_label.text = _build_intent_text(unit, battle_controller)
	threat_label.text = _build_threat_panel_text(unit, battle_controller)
	skill_card.visible = true
	_selected_skill_target_type = ""
	selected_skill_label.text = _compact_hud_text(_build_selected_skill_display({}), 48)
	selected_skill_label.visible = true
	skill_list_label.text = _compact_hud_text(_build_selected_skill_notes({}), 58)
	set_help_text(Loc.tr_text("ui.help_skill_pick"))
	_refresh_legend_strip()
	_refresh_action_summary()


func refresh_unit_panel(unit: BattleUnit, battle_controller: BattleController = null) -> void:
	_has_active_overwatch_coverage = _compute_active_overwatch_coverage(battle_controller)
	if unit == null or not is_instance_valid(unit):
		_clear_transient_preview(false)
		_inspected_unit = null
		inspect_panel.visible = false
		inspect_title_label.text = Loc.tr_text("ui.inspect_title_selected")
		unit_name_label.text = ""
		hp_label.text = ""
		status_label.text = ""
		tactical_label.text = ""
		terrain_label.text = ""
		terrain_detail_label.text = ""
		intent_label.text = ""
		threat_label.text = ""
		skill_card.visible = false
		_selected_skill_id = ""
		_selected_skill_target_type = ""
		selected_skill_label.visible = false
		skill_list_label.text = ""
		set_skill_buttons([])
		_refresh_legend_strip()
		_refresh_action_summary()
		return
	show_selected_unit(unit, battle_controller)


func show_skill_list(skill_ids: Array, unit: BattleUnit = null, config_loader: ConfigLoader = null) -> void:
	current_skill_ids = skill_ids.duplicate()
	skill_card.visible = not skill_ids.is_empty()
	skill_list_label.text = ""
	set_skill_buttons(current_skill_ids, unit, config_loader)
	set_help_text(Loc.tr_text("ui.help_skill_pick") if not skill_ids.is_empty() else "")
	_refresh_legend_strip()
	_refresh_action_summary()


func show_selected_skill(skill_data: Dictionary) -> void:
	_selected_skill_id = str(skill_data.get("id", ""))
	_selected_skill_target_type = str(skill_data.get("target_type", "tile"))
	selected_skill_label.text = _compact_hud_text(_build_selected_skill_display(skill_data), 48)
	selected_skill_label.visible = true
	skill_list_label.text = _compact_hud_text(_build_selected_skill_notes(skill_data), 58)
	set_help_text(Loc.tr_text("ui.board_hint_overwatch") if _is_overwatch_skill(skill_data) else _build_skill_targeting_help(skill_data))
	_refresh_skill_button_selection()
	_refresh_legend_strip()
	_refresh_action_summary()


func show_target_unit(unit: BattleUnit, battle_controller: BattleController = null) -> void:
	if _has_sticky_selected_unit() and unit != _acting_unit:
		_set_transient_preview(
			"悬停 · %s" % unit.get_identity_display_name(),
			_compact_hud_text("HP %d｜%s｜%s" % [unit.current_hp, _build_tactical_text(unit, battle_controller), _build_status_text(unit).replace("\n", " ")], 96),
			_compact_hud_text("%s｜%s" % [_build_intent_text(unit, battle_controller), _build_threat_panel_text(unit, battle_controller)], 90),
			"右侧保持当前选中单位，底栏显示悬停目标信息",
			"悬停目标\n%s" % _build_transient_hover_legend(),
			"悬停查看敌方信息"
		)
		return
	_clear_transient_preview(false)
	_inspected_unit = unit
	inspect_panel.visible = true
	inspect_title_label.text = Loc.tr_text("ui.inspect_title_hover")
	var extra: String = ""
	if unit.statuses.has("status_infection_stack"):
		extra = Loc.tr_text("ui.target_infection") % unit.statuses["status_infection_stack"].get("value", 0)
	unit_name_label.text = unit.get_identity_display_name()
	hp_label.text = Loc.tr_text("ui.hp_target_line") % [unit.current_hp, extra]
	status_label.text = _build_status_text(unit)
	tactical_label.text = _build_tactical_text(unit, battle_controller)
	terrain_label.text = _build_tile_text(unit, battle_controller)
	terrain_detail_label.text = _build_terrain_detail_text(unit.grid_pos, battle_controller)
	intent_label.text = _build_intent_text(unit, battle_controller)
	threat_label.text = _build_threat_panel_text(unit, battle_controller)
	skill_card.visible = false
	current_skill_ids.clear()
	_selected_skill_id = ""
	_selected_skill_target_type = ""
	selected_skill_label.text = ""
	selected_skill_label.visible = false
	skill_list_label.text = ""
	set_skill_buttons([])
	set_help_text(Loc.tr_text("ui.help_enemy_intent"))
	_refresh_legend_strip()
	_refresh_action_summary()


func show_hover_tile(cell: Vector2i, battle_controller: BattleController = null) -> void:
	if _has_sticky_selected_unit():
		_set_transient_preview(
			"悬停地格 · (%d,%d)" % [cell.x, cell.y],
			_compact_hud_text("%s｜%s" % [Loc.get_terrain_name(_get_terrain_id_at(cell, battle_controller)), _build_terrain_detail_text(cell, battle_controller)], 96),
			_compact_hud_text("%s｜%s" % [_build_cell_intent_text(cell, battle_controller), _build_cell_threat_text(cell, battle_controller)], 90),
			"右侧保持当前选中单位，底栏显示地格信息",
			"地格情报\n%s" % _build_transient_hover_legend(),
			"悬停查看地形与威胁"
		)
		return
	_clear_transient_preview(false)
	_inspected_unit = null
	inspect_panel.visible = true
	inspect_title_label.text = "悬停地格"
	unit_name_label.text = "%s · (%d,%d)" % [Loc.get_terrain_name(_get_terrain_id_at(cell, battle_controller)), cell.x, cell.y]
	hp_label.text = "当前格没有单位"
	status_label.text = Loc.tr_text("ui.inspect_status_header") + "\n" + Loc.tr_text("ui.status_none")
	tactical_label.text = "可查看地形与敌方意图"
	terrain_label.text = Loc.tr_text("ui.inspect_tile") % Loc.get_terrain_name(_get_terrain_id_at(cell, battle_controller))
	terrain_detail_label.text = _build_terrain_detail_text(cell, battle_controller)
	intent_label.text = _build_cell_intent_text(cell, battle_controller)
	threat_label.text = _build_cell_threat_text(cell, battle_controller)
	skill_card.visible = _acting_unit != null and is_instance_valid(_acting_unit) and not current_skill_ids.is_empty()
	selected_skill_label.visible = skill_card.visible and not _selected_skill_id.is_empty()
	_refresh_guidance_visibility()
	_refresh_legend_strip()
	_refresh_action_summary()


func show_move_preview(unit: BattleUnit, cell: Vector2i, path: Array[Vector2i], battle_controller: BattleController = null) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	if _has_sticky_selected_unit():
		var move_cost: int = max(path.size() - 1, 0)
		_set_transient_preview(
			"移动预览 · (%d,%d)" % [cell.x, cell.y],
			_compact_hud_text("消耗 %d｜剩余 %d/%d｜%s" % [move_cost, max(unit.move_points_remaining - move_cost, 0), unit.get_move(), _build_destination_cover_text(cell, unit, battle_controller)], 96),
			_compact_hud_text("%s｜%s" % [_build_destination_risk_text(cell, battle_controller), _build_cell_threat_text(cell, battle_controller)], 90),
			"确认后沿预览路径移动",
			"移动预览\n%s" % _build_transient_hover_legend(),
			"当前悬停格可作为移动终点"
		)
		return
	_clear_transient_preview(false)
	_inspected_unit = unit
	inspect_panel.visible = true
	inspect_title_label.text = "移动预览"
	unit_name_label.text = "%s → (%d,%d)" % [unit.get_identity_display_name(), cell.x, cell.y]
	var move_cost: int = max(path.size() - 1, 0)
	hp_label.text = "移动消耗 %d｜剩余 %d/%d" % [move_cost, max(unit.move_points_remaining - move_cost, 0), unit.get_move()]
	status_label.text = _build_status_text(unit)
	tactical_label.text = "%s\n%s" % [_build_destination_cover_text(cell, unit, battle_controller), _build_destination_risk_text(cell, battle_controller)]
	terrain_label.text = Loc.tr_text("ui.inspect_tile") % Loc.get_terrain_name(_get_terrain_id_at(cell, battle_controller))
	terrain_detail_label.text = _build_terrain_detail_text(cell, battle_controller)
	intent_label.text = "路径长度 %d 格" % move_cost
	threat_label.text = _build_cell_threat_text(cell, battle_controller)
	skill_card.visible = not current_skill_ids.is_empty()
	selected_skill_label.visible = not _selected_skill_id.is_empty()
	set_help_text("确认后沿预览路径移动")
	_refresh_legend_strip()
	_refresh_action_summary()


func show_attack_preview(attacker: BattleUnit, target: BattleUnit, battle_controller: BattleController = null) -> void:
	if attacker == null or target == null or not is_instance_valid(attacker) or not is_instance_valid(target):
		return
	var preview: Dictionary = _build_basic_attack_preview(attacker, target, battle_controller)
	if _has_sticky_selected_unit():
		_set_transient_preview(
			"攻击预览 · %s" % target.get_identity_display_name(),
			_compact_hud_text("预计伤害 %d｜命中后 HP %d｜%s" % [int(preview.get("damage", 0)), int(preview.get("remaining_hp", target.current_hp)), str(preview.get("cover_text", ""))], 96),
			_compact_hud_text("%s｜%s" % [str(preview.get("bonus_text", "")), _build_intent_text(target, battle_controller)], 90),
			"左键确认普通攻击",
			"攻击预览\n%s" % _build_transient_hover_legend(),
			"悬停敌人可直接预览普通攻击"
		)
		return
	_clear_transient_preview(false)
	_inspected_unit = target
	inspect_panel.visible = true
	inspect_title_label.text = "攻击预览"
	unit_name_label.text = "%s → %s" % [attacker.get_identity_display_name(), target.get_identity_display_name()]
	hp_label.text = "预计伤害 %d｜命中后 HP %d" % [int(preview.get("damage", 0)), int(preview.get("remaining_hp", target.current_hp))]
	status_label.text = _build_status_text(target)
	tactical_label.text = "%s\n%s" % [str(preview.get("cover_text", "")), str(preview.get("bonus_text", ""))]
	terrain_label.text = _build_tile_text(target, battle_controller)
	terrain_detail_label.text = _build_terrain_detail_text(target.grid_pos, battle_controller)
	intent_label.text = _build_intent_text(target, battle_controller)
	threat_label.text = _build_threat_panel_text(target, battle_controller)
	skill_card.visible = not current_skill_ids.is_empty()
	selected_skill_label.visible = not _selected_skill_id.is_empty()
	set_help_text("左键确认普通攻击")
	_refresh_legend_strip()
	_refresh_action_summary()


func show_skill_target_preview(caster: BattleUnit, skill_data: Dictionary, target: BattleUnit, cell: Vector2i, battle_controller: BattleController = null) -> void:
	if caster == null or not is_instance_valid(caster):
		return
	var target_name: String = Loc.get_terrain_name(_get_terrain_id_at(cell, battle_controller)) if target == null else target.get_identity_display_name()
	if _has_sticky_selected_unit():
		var is_overwatch_preview: bool = _is_overwatch_skill(skill_data)
		_set_transient_preview(
			"技能预览 · %s" % target_name,
			_compact_hud_text("%s｜目标格 (%d,%d)｜范围 %d" % [Loc.get_skill_name(skill_data), cell.x, cell.y, int(skill_data.get("range", 0))], 96),
			_compact_hud_text("%s｜%s" % [_build_skill_targeting_help(skill_data), _build_selected_skill_display(skill_data)], 90),
			Loc.tr_text("ui.board_hint_overwatch") if is_overwatch_preview else "棋盘上会显示技能范围和效果预估",
			"技能预览\n%s" % (Loc.tr_text("ui.board_legend_overwatch") if is_overwatch_preview else (Loc.tr_text("ui.board_legend_skill_unit") if str(skill_data.get("target_type", "tile")) == "unit" else Loc.tr_text("ui.board_legend_skill_tile"))),
			Loc.tr_text("ui.board_hint_overwatch") if is_overwatch_preview else "悬停目标可查看技能命中上下文"
		)
		return
	_clear_transient_preview(false)
	_inspected_unit = target
	inspect_panel.visible = true
	inspect_title_label.text = "技能预览"
	unit_name_label.text = "%s → %s" % [Loc.get_skill_name(skill_data), target_name]
	hp_label.text = "目标格 (%d,%d)｜范围 %d" % [cell.x, cell.y, int(skill_data.get("range", 0))]
	status_label.text = _build_status_text(target) if target != null and is_instance_valid(target) else Loc.tr_text("ui.inspect_status_header") + "\n" + Loc.tr_text("ui.status_none")
	tactical_label.text = _build_skill_targeting_help(skill_data)
	terrain_label.text = Loc.tr_text("ui.inspect_tile") % Loc.get_terrain_name(_get_terrain_id_at(cell, battle_controller))
	terrain_detail_label.text = _build_terrain_detail_text(cell, battle_controller)
	intent_label.text = _build_intent_text(target, battle_controller) if target != null and is_instance_valid(target) else _build_cell_intent_text(cell, battle_controller)
	threat_label.text = _build_selected_skill_display(skill_data)
	skill_card.visible = not current_skill_ids.is_empty()
	selected_skill_label.visible = true
	set_help_text("棋盘上会显示技能范围和效果预估")
	_refresh_legend_strip()
	_refresh_action_summary()


func clear_selection_info() -> void:
	_clear_transient_preview(false)
	inspect_panel.visible = false
	unit_name_label.text = ""
	hp_label.text = ""
	status_label.text = ""
	tactical_label.text = ""
	terrain_label.text = ""
	terrain_detail_label.text = ""
	intent_label.text = ""
	threat_label.text = ""
	selected_skill_label.text = ""
	selected_skill_label.visible = false
	skill_list_label.text = ""
	skill_card.visible = false
	_selected_skill_id = ""
	_selected_skill_target_type = ""
	_acting_unit = null
	current_skill_ids.clear()
	inspect_title_label.text = Loc.tr_text("ui.inspect_title_selected")
	set_skill_buttons([])
	_restore_default_help_text()
	_refresh_legend_strip()
	_refresh_action_summary()


func clear_messages() -> void:
	_reset_transient_preview_state()
	clear_tutorial_step_presentation()
	_default_message_text = ""
	message_label.text = ""
	_result_locked = false
	result_overlay.visible = false
	_default_help_text = ""
	help_label.text = ""
	help_label.visible = false
	_refresh_guidance_visibility()
	_refresh_legend_strip()
	_refresh_action_summary()


func show_move_cells(cells: Array[Vector2i]) -> void:
	move_cells = cells


func show_result(victory: bool, message: String, score_text: String = "", has_next_stage: bool = false) -> void:
	_result_locked = true
	turn_banner.visible = false
	result_overlay.visible = true
	result_title_label.text = Loc.tr_text("ui.result_victory") if victory else Loc.tr_text("ui.result_defeat")
	result_message_label.text = message
	result_score_label.text = Loc.tr_text("ui.result_score") % score_text
	result_score_label.visible = not score_text.is_empty()
	result_next_button.visible = victory and has_next_stage
	_default_message_text = Loc.tr_text("ui.battle_outcome_line") % [Loc.tr_text("ui.result_victory") if victory else Loc.tr_text("ui.result_defeat"), message]
	message_label.text = _compact_hud_text(_default_message_text, 56)
	result_title_label.modulate = Color(0.88, 1.0, 0.82, 1.0) if victory else Color(1.0, 0.80, 0.78, 1.0)
	set_help_text(Loc.tr_text("ui.result_help"), true)


func set_message(text: String) -> void:
	if _result_locked:
		return
	_default_message_text = text.strip_edges()
	if _preview_active and not _preview_message_text.is_empty():
		message_label.text = _compact_hud_text(_preview_message_text, 56)
		return
	message_label.text = _compact_hud_text(_default_message_text, 56)


func get_message_text() -> String:
	if _result_locked:
		return _compact_hud_text(_default_message_text, 56)
	return message_label.text


func set_help_text(text: String, persist_as_default: bool = false) -> void:
	var trimmed_text: String = text.strip_edges()
	if persist_as_default:
		_default_help_text = trimmed_text
	if _tutorial_step_active and not _preview_active:
		if persist_as_default:
			_tutorial_help_text = trimmed_text
		_restore_default_help_text()
		return
	help_label.text = _compact_hud_text(trimmed_text, 72)
	help_label.visible = not trimmed_text.is_empty()
	_refresh_guidance_visibility()
	_refresh_legend_strip()
	_refresh_action_summary()


func set_tutorial_step_presentation(data: Dictionary) -> void:
	_tutorial_step_active = true
	_tutorial_action_title = str(data.get("action_title", "")).strip_edges()
	_tutorial_action_state = str(data.get("action_state", "")).strip_edges()
	_tutorial_action_hint = str(data.get("action_hint", "")).strip_edges()
	_tutorial_help_text = str(data.get("help_text", "")).strip_edges()
	_tutorial_legend_text = str(data.get("legend_text", "")).strip_edges()
	_tutorial_rail_text = str(data.get("rail_text", "")).strip_edges()
	_restore_default_help_text()
	_refresh_legend_strip()
	_refresh_action_summary()


func clear_tutorial_step_presentation() -> void:
	_tutorial_step_active = false
	_tutorial_action_title = ""
	_tutorial_action_state = ""
	_tutorial_action_hint = ""
	_tutorial_help_text = ""
	_tutorial_legend_text = ""
	_tutorial_rail_text = ""
	_restore_default_help_text()
	_refresh_legend_strip()
	_refresh_action_summary()


func clear_default_help_text() -> void:
	_default_help_text = ""
	help_label.text = ""
	help_label.visible = false
	_refresh_guidance_visibility()
	_refresh_legend_strip()
	_refresh_action_summary()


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
	if pause_menu.visible:
		turn_banner.visible = false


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


func _refresh_skill_button_selection() -> void:
	for i in range(_skill_buttons.size()):
		var button: Button = _skill_buttons[i]
		if not button.visible:
			button.modulate = Color(1, 1, 1, 1)
			button.scale = Vector2.ONE
			continue
		var is_selected: bool = i < current_skill_ids.size() and str(current_skill_ids[i]) == _selected_skill_id and not _selected_skill_id.is_empty()
		button.modulate = Color(1, 1, 1, 1)
		button.scale = Vector2(1.02, 1.02) if is_selected else Vector2.ONE
		_style_skill_button(button, is_selected, button.disabled)
		if i < current_skill_ids.size():
			var skill_name: String = Loc.tr_text("skill.%s" % str(current_skill_ids[i]), str(current_skill_ids[i]))
			var ap_cost: int = int(button.get_meta("skill_ap_cost", 1))
			var skill_label: String = "%d. %s [%dAP]" % [i + 1, skill_name, ap_cost]
			button.text = Loc.tr_text("ui.skill_selected_badge") % ("%s [%dAP]" % [skill_name, ap_cost]) if is_selected else skill_label


func is_result_locked() -> bool:
	return _result_locked


func _build_status_text(unit: BattleUnit) -> String:
	if unit.statuses.is_empty():
		return "%s\n%s" % [Loc.tr_text("ui.inspect_status_header"), Loc.tr_text("ui.status_none")]
	var lines: Array[String] = []
	for status_id in unit.statuses.keys():
		var info: Dictionary = unit.statuses[status_id]
		lines.append(Loc.tr_text("ui.status_format") % [Loc.get_status_name(str(status_id)), info.get("value", 0), info.get("duration", 0)])
	return "%s\n%s" % [Loc.tr_text("ui.inspect_status_header"), "\n".join(lines)]


func _build_tactical_text(unit: BattleUnit, battle_controller: BattleController) -> String:
	var faction_text: String = Loc.tr_text("ui.side_human")
	match unit.get_faction():
		"mutant":
			faction_text = Loc.tr_text("ui.side_mutant")
		"neutral":
			faction_text = unit.get_identity_display_name()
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
	return "%s\n%s" % [Loc.tr_text("ui.inspect_tactical") % [faction_text, cover_text, infection_value], Loc.tr_text("ui.inspect_role") % _build_role_hint_text(unit)]


func _build_intent_text(unit: BattleUnit, battle_controller: BattleController) -> String:
	if battle_controller == null:
		return Loc.tr_text("ui.inspect_intent") % Loc.tr_text("ui.intent_panel_none")
	if unit != null and unit.get_faction() == battle_controller.get_current_enemy_faction():
		var own_intent: Dictionary = battle_controller.enemy_intents.get(unit.get_id(), {})
		if not own_intent.is_empty():
			return Loc.tr_text("ui.inspect_intent") % _describe_own_intent(unit, own_intent, battle_controller)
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


func _build_threat_panel_text(unit: BattleUnit, battle_controller: BattleController) -> String:
	if unit == null:
		return ""
	if battle_controller != null and unit.get_faction() == battle_controller.get_current_enemy_faction():
		var own_intent: Dictionary = battle_controller.enemy_intents.get(unit.get_id(), {})
		if own_intent.is_empty():
			return Loc.tr_text("ui.inspect_threat_idle")
		return _describe_enemy_target_text(own_intent, battle_controller)
	return "%s\n%s" % [Loc.tr_text("ui.target_danger") % _build_threat_text(unit, battle_controller), _build_threat_stack_text(unit, battle_controller)]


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
		return Loc.tr_text("ui.skill_none")
	var skill_name: String = Loc.get_skill_name(skill_data)
	return "%s · %s" % [Loc.tr_text("ui.skill_current") % skill_name, _build_skill_summary(skill_data)]


func _build_selected_skill_notes(skill_data: Dictionary) -> String:
	if skill_data.is_empty():
		return Loc.tr_text("ui.inspect_skill_hint") % Loc.tr_text("ui.inspect_skill_hint_none")
	return Loc.tr_text("ui.inspect_skill_combo_tip") % _build_skill_combo_tip(str(skill_data.get("id", "")))


func _build_tile_text(unit: BattleUnit, battle_controller: BattleController) -> String:
	var terrain_id: String = _get_terrain_id_at(unit.grid_pos if unit != null else Vector2i.ZERO, battle_controller)
	return Loc.tr_text("ui.inspect_tile") % Loc.get_terrain_name(terrain_id)


func _build_terrain_detail_text(cell: Vector2i, battle_controller: BattleController) -> String:
	var terrain_id: String = _get_terrain_id_at(cell, battle_controller)
	var terrain_explanation_key: String = "ui.terrain_explain_floor"
	match terrain_id:
		"terrain_barricade":
			terrain_explanation_key = "ui.terrain_explain_barricade"
		"terrain_electric_trap":
			terrain_explanation_key = "ui.terrain_explain_electric_trap"
		"terrain_fire_zone":
			terrain_explanation_key = "ui.terrain_explain_fire_zone"
		"terrain_pollution":
			terrain_explanation_key = "ui.terrain_explain_pollution"
		"terrain_objective_core":
			terrain_explanation_key = "ui.terrain_explain_core"
		"terrain_exit_point":
			terrain_explanation_key = "ui.terrain_explain_exit"
		"terrain_barricade_slot":
			terrain_explanation_key = "ui.terrain_explain_barricade_slot"
		"terrain_pollution_slot":
			terrain_explanation_key = "ui.terrain_explain_pollution_slot"
		"terrain_wall":
			terrain_explanation_key = "ui.terrain_explain_wall"
	return _compact_hud_text("%s｜%s" % [Loc.tr_text(terrain_explanation_key), Loc.tr_text("ui.inspect_combo") % _build_combo_hint_text(cell, battle_controller)], 72)


func _get_terrain_id_at(cell: Vector2i, battle_controller: BattleController) -> String:
	if battle_controller == null:
		return "terrain_floor"
	if battle_controller.terrain_manager != null:
		var terrain: Dictionary = battle_controller.terrain_manager.get_terrain_at(cell)
		if not terrain.is_empty():
			return str(terrain.get("terrain_id", "terrain_floor"))
	if battle_controller.board_controller == null:
		return "terrain_floor"
	return str(battle_controller.board_controller.get_tile_id(cell))


func _describe_own_intent(unit: BattleUnit, intent: Dictionary, battle_controller: BattleController) -> String:
	var target_cell: Vector2i = intent.get("target_cell", unit.grid_pos) as Vector2i
	var target_unit: BattleUnit = battle_controller.get_unit_at_cell(target_cell)
	var target_text: String = Loc.tr_text("ui.intent_tile_only")
	if target_unit != null and is_instance_valid(target_unit) and target_unit != unit:
		target_text = target_unit.get_identity_display_name()
	match str(intent.get("type", "wait")):
		"attack":
			return Loc.tr_text("ui.inspect_enemy_plan_attack") % target_text
		"skill":
			return Loc.tr_text("ui.inspect_enemy_plan_skill") % target_text
		"move":
			return Loc.tr_text("ui.inspect_enemy_plan_move") % target_text
		_:
			return Loc.tr_text("ui.intent_panel_none")


func _describe_enemy_target_text(intent: Dictionary, battle_controller: BattleController) -> String:
	var target_cell_variant: Variant = intent.get("target_cell", null)
	if target_cell_variant == null:
		return Loc.tr_text("ui.inspect_threat_idle")
	var target_cell: Vector2i = target_cell_variant as Vector2i
	var target_unit: BattleUnit = battle_controller.get_unit_at_cell(target_cell)
	var target_text: String = Loc.tr_text("ui.intent_tile_only")
	if target_unit != null and is_instance_valid(target_unit):
		target_text = target_unit.get_identity_display_name()
	return Loc.tr_text("ui.inspect_enemy_target") % target_text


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


func _build_basic_attack_preview(attacker: BattleUnit, target: BattleUnit, battle_controller: BattleController) -> Dictionary:
	var damage: int = max(1, int(attacker.get_attack_data().get("damage", 0)))
	var cover_level: int = 0
	if battle_controller != null and battle_controller.board_controller != null:
		cover_level = battle_controller.board_controller.get_cover_level(attacker.grid_pos, target.grid_pos)
	if cover_level > 0 and battle_controller != null and battle_controller.board_controller != null and battle_controller.board_controller.get_distance(attacker.grid_pos, target.grid_pos) > 1:
		damage = max(1, damage - cover_level)
	var bonus_parts: Array[String] = []
	if target.statuses.has("status_tactical_mark"):
		damage += 1
		bonus_parts.append("战术标记 +1")
	if target.statuses.has("status_hunt_mark"):
		damage += 1
		bonus_parts.append("狩猎标记 +1感染")
	return {
		"damage": damage,
		"remaining_hp": max(target.current_hp - damage, 0),
		"cover_text": "掩体 %s" % _cover_label_from_level(cover_level),
		"bonus_text": "无额外修正" if bonus_parts.is_empty() else "/".join(bonus_parts)
	}


func _build_destination_cover_text(cell: Vector2i, unit: BattleUnit, battle_controller: BattleController) -> String:
	if battle_controller == null or battle_controller.board_controller == null:
		return "掩体未知"
	var enemy_faction: String = "mutant" if unit.get_faction() != "mutant" else "human"
	var cover_level: int = 0
	for other_unit in battle_controller.get_units_by_faction(enemy_faction):
		if not is_instance_valid(other_unit):
			continue
		cover_level = max(cover_level, battle_controller.board_controller.get_cover_level(other_unit.grid_pos, cell))
	return "落点掩体 %s" % _cover_label_from_level(cover_level)


func _build_destination_risk_text(cell: Vector2i, battle_controller: BattleController) -> String:
	var threat_count: int = 0
	if battle_controller != null:
		for intent in battle_controller.enemy_intents.values():
			var target_cell_variant: Variant = intent.get("target_cell", null)
			if target_cell_variant != null and (target_cell_variant as Vector2i) == cell:
				threat_count += 1
	return "敌方意图锁定 %d" % threat_count


func _build_cell_intent_text(cell: Vector2i, battle_controller: BattleController) -> String:
	if battle_controller == null:
		return Loc.tr_text("ui.inspect_intent") % Loc.tr_text("ui.intent_panel_none")
	var intents: Array[String] = []
	for intent in battle_controller.enemy_intents.values():
		var target_cell_variant: Variant = intent.get("target_cell", null)
		if target_cell_variant == null or (target_cell_variant as Vector2i) != cell:
			continue
		match str(intent.get("type", "wait")):
			"attack":
				intents.append(Loc.tr_text("ui.intent_panel_attack"))
			"skill":
				intents.append(Loc.tr_text("ui.intent_panel_skill"))
			"move":
				intents.append(Loc.tr_text("ui.intent_panel_move"))
	if intents.is_empty():
		return Loc.tr_text("ui.inspect_intent") % Loc.tr_text("ui.intent_panel_none")
	return Loc.tr_text("ui.inspect_intent") % ", ".join(intents)


func _build_cell_threat_text(cell: Vector2i, battle_controller: BattleController) -> String:
	var threat_count: int = 0
	if battle_controller != null:
		for intent in battle_controller.enemy_intents.values():
			var target_cell_variant: Variant = intent.get("target_cell", null)
			if target_cell_variant != null and (target_cell_variant as Vector2i) == cell:
				threat_count += 1
	return "该格被 %d 个敌方意图覆盖" % threat_count


func _cover_label_from_level(level: int) -> String:
	if level <= 0:
		return Loc.tr_text("ui.cover_none")
	if level == 1:
		return Loc.tr_text("ui.cover_half")
	return Loc.tr_text("ui.cover_full")


func _build_skill_targeting_help(skill_data: Dictionary) -> String:
	var target_type: String = str(skill_data.get("target_type", "tile"))
	var range_value: int = int(skill_data.get("range", 0))
	var target_filter: String = str(skill_data.get("target_filter", "any"))
	if target_type == "self":
		return "对自己施放｜范围 %d" % range_value
	if target_type == "unit":
		if target_filter == "ally":
			return "对友军施放｜范围 %d" % range_value
		if target_filter == "enemy":
			return "对敌人施放｜范围 %d" % range_value
		return "对单位施放｜范围 %d" % range_value
	return "对地格施放｜范围 %d" % range_value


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
	return unit.get_identity_role_text()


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
	objective_title_label.text = Loc.tr_text("ui.objective_header")
	context_section_label.text = Loc.tr_text("ui.context_header")
	guidance_section_label.text = Loc.tr_text("ui.guidance_header")
	state_section_label.text = Loc.tr_text("ui.inspect_state_section")
	terrain_section_label.text = Loc.tr_text("ui.inspect_terrain_section")
	threat_section_label.text = Loc.tr_text("ui.inspect_threat_section")
	skill_section_label.text = Loc.tr_text("ui.inspect_skill_section")
	legend_title_label.text = Loc.tr_text("ui.board_legend_title")
	action_section_label.text = Loc.tr_text("ui.command_header")
	controls_section_label.text = Loc.tr_text("ui.command_controls_header")
	_refresh_objective_panel()
	_refresh_legend_strip()
	_refresh_action_summary()


func _apply_visual_style() -> void:
	_style_action_button(undo_button, COLOR_ACTION_FILL, COLOR_ACTION_BORDER, false)
	_style_action_button(redo_button, COLOR_ACTION_FILL, COLOR_ACTION_BORDER, false)
	_style_action_button(end_turn_button, COLOR_END_TURN_FILL_DAY, COLOR_END_TURN_BORDER_DAY, true)
	_style_action_button(resume_button, COLOR_ACTION_FILL, COLOR_ACTION_BORDER, false)
	_style_action_button(pause_restart_button, Color(0.18, 0.16, 0.28, 0.96), Color(0.62, 0.72, 0.92, 0.86), false)
	_style_action_button(pause_back_button, Color(0.16, 0.12, 0.14, 0.96), Color(0.56, 0.34, 0.38, 0.78), false)
	_style_action_button(result_retry_button, COLOR_ACTION_FILL, COLOR_ACTION_BORDER, false)
	_style_action_button(result_next_button, Color(0.20, 0.32, 0.24, 0.96), Color(0.70, 0.96, 0.82, 0.86), true)
	_style_action_button(result_menu_button, Color(0.16, 0.12, 0.14, 0.96), Color(0.56, 0.34, 0.38, 0.78), false)
	for button in _skill_buttons:
		_style_skill_button(button, false, false)


func _apply_phase_visuals() -> void:
	if _current_phase == "day":
		phase_label.modulate = Color(0.98, 0.88, 0.56, 1.0)
		turn_label.modulate = Color(0.98, 0.98, 1.0, 1.0)
		objective_label.modulate = Color(0.92, 0.97, 1.0, 1.0)
		objective_detail_label.modulate = Color(0.76, 0.90, 0.96, 1.0)
		failure_hint_label.modulate = Color(1.0, 0.86, 0.68, 1.0)
		top_bar.modulate = Color(1.0, 1.0, 1.0, 1.0)
		info_panel.modulate = Color(0.98, 0.99, 1.0, 1.0)
		action_panel.modulate = Color(0.98, 0.99, 1.0, 1.0)
		_style_action_button(end_turn_button, COLOR_END_TURN_FILL_DAY, COLOR_END_TURN_BORDER_DAY, true)
	else:
		phase_label.modulate = Color(0.74, 0.92, 0.72, 1.0)
		turn_label.modulate = Color(0.94, 1.0, 0.94, 1.0)
		objective_label.modulate = Color(0.86, 0.98, 0.88, 1.0)
		objective_detail_label.modulate = Color(0.76, 0.94, 0.84, 1.0)
		failure_hint_label.modulate = Color(0.94, 1.0, 0.86, 1.0)
		top_bar.modulate = Color(0.96, 1.0, 0.96, 1.0)
		info_panel.modulate = Color(0.94, 1.0, 0.94, 1.0)
		action_panel.modulate = Color(0.94, 1.0, 0.94, 1.0)
		_style_action_button(end_turn_button, COLOR_END_TURN_FILL_NIGHT, COLOR_END_TURN_BORDER_NIGHT, true)


func _restore_default_help_text() -> void:
	if _preview_active:
		help_label.text = _compact_hud_text(_preview_help_text, 72)
		help_label.visible = not _preview_help_text.is_empty()
		_refresh_guidance_visibility()
		_refresh_legend_strip()
		return
	if _tutorial_step_active:
		help_label.text = _compact_hud_text(_tutorial_help_text, 72)
		help_label.visible = not _tutorial_help_text.is_empty()
		_refresh_guidance_visibility()
		_refresh_legend_strip()
		return
	help_label.text = _default_help_text
	help_label.visible = not _default_help_text.is_empty()
	_refresh_guidance_visibility()
	_refresh_legend_strip()


func _refresh_objective_panel() -> void:
	objective_detail_label.visible = not _objective_detail_text.is_empty()
	failure_hint_label.visible = not _failure_hint_text.is_empty()
	objective_detail_label.text = _compact_hud_text(_objective_detail_text, 44)
	failure_hint_label.text = _compact_hud_text(_failure_hint_text, 40)


func _refresh_legend_strip() -> void:
	if _preview_active:
		legend_label.text = _compact_hud_text(_preview_legend_text, 56)
		rail_label.text = _compact_hud_text(_preview_rail_text, 42)
		return
	if _tutorial_step_active:
		legend_label.text = _compact_hud_text(_tutorial_legend_text, 56)
		rail_label.text = _compact_hud_text(_tutorial_rail_text, 42)
		return
	legend_label.text = _build_legend_text()
	rail_label.text = _build_rail_text()


func _refresh_action_summary() -> void:
	if _preview_active:
		action_unit_label.text = _compact_hud_text(_preview_title_text, 34)
		action_state_label.text = _compact_hud_text(_preview_state_text, 96)
		action_hint_label.text = _compact_hud_text(_preview_hint_text, 90)
		return
	if _tutorial_step_active:
		action_unit_label.text = _compact_hud_text(_tutorial_action_title, 34)
		action_state_label.text = _compact_hud_text(_tutorial_action_state, 96)
		action_hint_label.text = _compact_hud_text(_tutorial_action_hint, 90)
		return
	var command_unit: BattleUnit = _acting_unit if _acting_unit != null and is_instance_valid(_acting_unit) else null
	if command_unit == null:
		action_unit_label.text = Loc.tr_text("ui.command_unselected")
		action_state_label.text = Loc.tr_text("ui.command_unselected_detail")
	else:
		action_unit_label.text = _compact_hud_text("%s · %s" % [Loc.tr_text("ui.command_active_header"), command_unit.get_identity_display_name()], 34)
		var state_rows: Array[String] = []
		if not hp_label.text.is_empty():
			state_rows.append(hp_label.text)
		if not tactical_label.text.is_empty():
			state_rows.append(tactical_label.text)
		if not status_label.text.is_empty() and status_label.text.find(Loc.tr_text("ui.status_none")) == -1:
			state_rows.append(status_label.text)
		action_state_label.text = _compact_hud_text(" | ".join(state_rows), 96)

	var hint_rows: Array[String] = []
	if not _selected_skill_id.is_empty() and selected_skill_label.visible and not selected_skill_label.text.is_empty():
		hint_rows.append(selected_skill_label.text.replace("\n", " | "))
	elif not current_skill_ids.is_empty():
		hint_rows.append(Loc.tr_text("ui.command_skill_idle"))
	if help_label.visible and not help_label.text.is_empty() and _selected_skill_id.is_empty() and current_skill_ids.is_empty():
		hint_rows.append(Loc.tr_text("ui.command_guidance_external"))
	if hint_rows.is_empty():
		hint_rows.append(Loc.tr_text("ui.help_default"))
	action_hint_label.text = _compact_hud_text(" | ".join(hint_rows), 90)


func _build_legend_text() -> String:
	if not _selected_skill_id.is_empty():
		var selected_marker_text: String = Loc.tr_text("ui.board_legend_skill_tile")
		if _selected_skill_target_type == "unit":
			selected_marker_text = Loc.tr_text("ui.board_legend_skill_unit")
		if _selected_skill_id == "skill_human_overwatch" or _selected_skill_id == "skill_hero_day_hold_line":
			selected_marker_text = Loc.tr_text("ui.board_legend_overwatch")
		return "%s\n%s\n%s\n%s\n%s" % [selected_marker_text, Loc.tr_text("ui.board_legend_enemy_attack"), Loc.tr_text("ui.board_legend_enemy_skill"), Loc.tr_text("ui.board_legend_enemy_move"), Loc.tr_text("ui.board_legend_enemy_focus_stack")]
	if _has_active_overwatch_coverage:
		return "%s\n%s\n%s\n%s\n%s" % [Loc.tr_text("ui.board_legend_overwatch"), Loc.tr_text("ui.board_legend_enemy_attack"), Loc.tr_text("ui.board_legend_enemy_skill"), Loc.tr_text("ui.board_legend_enemy_move"), Loc.tr_text("ui.board_legend_enemy_focus_stack")]
	if _acting_unit != null and is_instance_valid(_acting_unit) and _acting_unit.has_action_points_for_attack():
		return "%s\n%s\n%s\n%s\n%s" % [Loc.tr_text("ui.board_legend_basic_attack"), Loc.tr_text("ui.board_legend_enemy_attack"), Loc.tr_text("ui.board_legend_enemy_skill"), Loc.tr_text("ui.board_legend_enemy_move"), Loc.tr_text("ui.board_legend_enemy_focus_stack")]
	if not current_skill_ids.is_empty():
		return "%s\n%s\n%s\n%s" % [Loc.tr_text("ui.board_legend_enemy_attack"), Loc.tr_text("ui.board_legend_enemy_skill"), Loc.tr_text("ui.board_legend_enemy_move"), Loc.tr_text("ui.board_legend_enemy_focus_stack")]
	return "%s\n%s\n%s\n%s" % [Loc.tr_text("ui.board_legend_enemy_attack"), Loc.tr_text("ui.board_legend_enemy_skill"), Loc.tr_text("ui.board_legend_enemy_move"), Loc.tr_text("ui.board_legend_enemy_focus_stack")]


func _build_rail_text() -> String:
	if not _selected_skill_id.is_empty():
		if _selected_skill_id == "skill_human_overwatch" or _selected_skill_id == "skill_hero_day_hold_line":
			return Loc.tr_text("ui.board_hint_overwatch")
		return Loc.tr_text("ui.board_hint_skill_active")
	if _has_active_overwatch_coverage:
		return Loc.tr_text("ui.board_hint_overwatch")
	if _acting_unit != null and is_instance_valid(_acting_unit) and _acting_unit.has_action_points_for_attack():
		return Loc.tr_text("ui.board_hint_basic_attack")
	if not current_skill_ids.is_empty():
		return Loc.tr_text("ui.board_hint_skill_pick")
	return ""


func _build_transient_hover_legend() -> String:
	if _has_active_overwatch_coverage:
		return Loc.tr_text("ui.board_legend_overwatch")
	if _acting_unit != null and is_instance_valid(_acting_unit) and _selected_skill_id.is_empty() and _acting_unit.has_action_points_for_attack():
		return Loc.tr_text("ui.board_legend_basic_attack")
	return Loc.tr_text("ui.board_legend_enemy_attack")


func _is_overwatch_skill(skill_data: Dictionary) -> bool:
	var skill_id: String = str(skill_data.get("id", ""))
	return skill_id == "skill_human_overwatch" or skill_id == "skill_hero_day_hold_line"


func _compute_active_overwatch_coverage(battle_controller: BattleController) -> bool:
	if battle_controller == null:
		return false
	for unit in battle_controller.get_units_by_faction(battle_controller.get_current_player_faction()):
		if is_instance_valid(unit) and unit.statuses.has("status_overwatch_ready"):
			return true
	return false


func _refresh_guidance_visibility() -> void:
	guidance_section_label.visible = help_label.visible


func _has_sticky_selected_unit() -> bool:
	return _acting_unit != null and is_instance_valid(_acting_unit)


func _set_transient_preview(title: String, state: String, hint: String, help_text: String = "", legend_text: String = "", rail_text: String = "") -> void:
	if _result_locked:
		return
	_preview_active = true
	_preview_title_text = title.strip_edges()
	_preview_message_text = title.strip_edges()
	_preview_state_text = state.strip_edges()
	_preview_hint_text = hint.strip_edges()
	_preview_help_text = help_text.strip_edges()
	_preview_legend_text = legend_text.strip_edges()
	_preview_rail_text = rail_text.strip_edges()
	message_label.text = _compact_hud_text(_preview_message_text, 56)
	help_label.text = _compact_hud_text(_preview_help_text, 72)
	help_label.visible = not _preview_help_text.is_empty()
	_refresh_guidance_visibility()
	_refresh_legend_strip()
	_refresh_action_summary()


func _clear_transient_preview(refresh_summary: bool = true) -> void:
	_reset_transient_preview_state()
	if _result_locked:
		return
	message_label.text = _compact_hud_text(_default_message_text, 56)
	if refresh_summary:
		_restore_default_help_text()
		_refresh_action_summary()


func _reset_transient_preview_state() -> void:
	_preview_active = false
	_preview_title_text = ""
	_preview_message_text = ""
	_preview_state_text = ""
	_preview_hint_text = ""
	_preview_help_text = ""
	_preview_legend_text = ""
	_preview_rail_text = ""


func _compact_hud_text(text: String, max_chars: int) -> String:
	var compact_text: String = text.replace("\n", " ").strip_edges()
	if compact_text.length() <= max_chars:
		return compact_text
	return "%s…" % compact_text.substr(0, max_chars)


func _style_action_button(button: Button, fill: Color, border: Color, emphasized: bool) -> void:
	button.add_theme_stylebox_override("normal", _make_button_style(fill, border, emphasized))
	button.add_theme_stylebox_override("hover", _make_button_style(fill.lightened(0.08), border.lightened(0.08), emphasized))
	button.add_theme_stylebox_override("pressed", _make_button_style(fill.darkened(0.08), border, emphasized))
	button.add_theme_stylebox_override("focus", _make_button_style(fill.lightened(0.10), COLOR_TEXT_ACCENT, emphasized))
	button.add_theme_stylebox_override("disabled", _make_button_style(fill.darkened(0.22), Color(border.r, border.g, border.b, 0.28), emphasized))
	button.add_theme_color_override("font_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_hover_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_pressed_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_focus_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_disabled_color", Color(COLOR_TEXT_MUTED.r, COLOR_TEXT_MUTED.g, COLOR_TEXT_MUTED.b, 0.50))


func _style_skill_button(button: Button, is_selected: bool, is_disabled: bool) -> void:
	var fill: Color = COLOR_SKILL_SELECTED_FILL if is_selected else COLOR_SKILL_FILL
	var border: Color = COLOR_SKILL_SELECTED_BORDER if is_selected else COLOR_SKILL_BORDER
	button.add_theme_stylebox_override("normal", _make_button_style(fill, border, true))
	button.add_theme_stylebox_override("hover", _make_button_style(fill.lightened(0.08), border.lightened(0.08), true))
	button.add_theme_stylebox_override("pressed", _make_button_style(fill.darkened(0.08), border, true))
	button.add_theme_stylebox_override("focus", _make_button_style(fill.lightened(0.10), COLOR_TEXT_ACCENT, true))
	button.add_theme_stylebox_override("disabled", _make_button_style(fill.darkened(0.22), Color(border.r, border.g, border.b, 0.28), true))
	button.add_theme_color_override("font_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_hover_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_pressed_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_focus_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_disabled_color", Color(COLOR_TEXT_MUTED.r, COLOR_TEXT_MUTED.g, COLOR_TEXT_MUTED.b, 0.50 if is_disabled else 1.0))


func _make_button_style(fill: Color, border: Color, compact: bool = false) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = border
	style.corner_radius_top_left = 16 if compact else 14
	style.corner_radius_top_right = 16 if compact else 14
	style.corner_radius_bottom_right = 16 if compact else 14
	style.corner_radius_bottom_left = 16 if compact else 14
	style.shadow_color = Color(0, 0, 0, 0.24)
	style.shadow_size = 10 if compact else 8
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style
