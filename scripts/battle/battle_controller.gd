extends Node2D
class_name BattleController


signal battle_exited
signal battle_finished(victory: bool, encounter_id: String)

const CAMPAIGN_ID: String = "campaign_ch1"

@onready var battlefield_pivot: Node2D = $BattlefieldPivot
@onready var battlefield_root: Node2D = $BattlefieldPivot/BattlefieldRoot
@onready var board_controller: BoardController = $BattlefieldPivot/BattlefieldRoot/Board
@onready var units_root: Node2D = $BattlefieldPivot/BattlefieldRoot/Units
@onready var terrain_effects_root: Node2D = $BattlefieldPivot/BattlefieldRoot/TerrainEffects
@onready var overlays_root: Node2D = $BattlefieldPivot/BattlefieldRoot/Overlays
@onready var effects_root: Node2D = $BattlefieldPivot/BattlefieldRoot/Effects
@onready var canvas_layer: CanvasLayer = $CanvasLayer
@onready var battle_ui: BattleUI = $CanvasLayer/BattleUI
@onready var turn_controller: TurnController = $TurnController
@onready var status_manager: StatusManager = $StatusManager
@onready var infection_system: InfectionSystem = $InfectionSystem
@onready var terrain_manager: TerrainManager = $TerrainManager
@onready var action_resolver: ActionResolver = $ActionResolver
@onready var unit_ai: UnitAI = $UnitAI
@onready var input_controller: InputController = $InputController
@onready var battle_camera_controller: BattleCameraController = $BattleCameraController

var config_loader: ConfigLoader
var units: Array[BattleUnit] = []
var current_encounter: Dictionary = {}
var current_encounter_id: String = ""
var objective_progress: int = 0
var battle_started: bool = false
var undo_history: Array[Dictionary] = []
var redo_history: Array[Dictionary] = []
var enemy_intents: Dictionary = {}
var _campaign_data: Dictionary = {}
var _progression_tracking_enabled: bool = true
var _campaign_service: CampaignService = CampaignService.new()
var _active_movement_tweens: int = 0


func _ready() -> void:
	config_loader = ConfigLoader.new()
	_campaign_data = _campaign_service.load_campaign(CAMPAIGN_ID)
	board_controller.terrain_manager = terrain_manager
	board_controller.battle_controller = self
	turn_controller.turn_changed.connect(_on_turn_changed)
	battle_ui.end_turn_requested.connect(_on_end_turn_requested)
	battle_ui.undo_requested.connect(_on_undo_requested)
	battle_ui.redo_requested.connect(_on_redo_requested)
	battle_ui.restart_requested.connect(_on_restart_requested)
	battle_ui.back_to_menu_requested.connect(_on_back_to_menu_requested)
	battle_ui.next_stage_requested.connect(_on_next_stage_requested)
	battle_ui.skill_selected.connect(_on_skill_selected)
	input_controller.battle_controller = self
	input_controller.board_controller = board_controller
	input_controller.action_resolver = action_resolver
	input_controller.battle_ui = battle_ui
	unit_ai.board_controller = board_controller
	battle_camera_controller.setup(battlefield_pivot, battle_ui)
	battle_ui.visible = false
	get_viewport().size_changed.connect(_layout_battlefield)
	_layout_battlefield()
	visible = false


func start_battle(encounter_id: String) -> bool:
	battle_started = false
	RuntimeLog.write_log("battle", "start battle", {"encounter_id": encounter_id})
	if encounter_id.is_empty():
		push_error("start_battle called with empty encounter_id")
		battle_ui.show_result(false, "关卡 ID 为空，无法开始战斗")
		battle_ui.visible = false
		visible = false
		return false

	input_controller.clear_selection()
	clear_undo_history()
	current_encounter = config_loader.load_encounter(encounter_id)
	if current_encounter.is_empty():
		push_error("Failed to load encounter: %s" % encounter_id)
		battle_ui.show_result(false, "关卡数据加载失败：%s" % encounter_id)
		battle_ui.visible = false
		visible = false
		return false

	var map_id: String = str(current_encounter.get("map_id", ""))
	RuntimeLog.write_log("battle", "encounter loaded", {"encounter_id": encounter_id, "map_id": map_id, "phase": str(current_encounter.get("phase", ""))})
	if map_id.is_empty():
		push_error("Encounter missing map_id: %s" % encounter_id)
		battle_ui.show_result(false, "关卡缺少地图配置：%s" % encounter_id)
		battle_ui.visible = false
		visible = false
		return false

	visible = true
	current_encounter_id = encounter_id
	objective_progress = 0
	clear_undo_history()
	_clear_existing_units()
	terrain_manager.active_terrain.clear()

	var map_data: Dictionary = config_loader.load_map(map_id)
	if map_data.is_empty():
		push_error("Failed to load map: %s" % map_id)
		battle_ui.show_result(false, "地图数据加载失败：%s" % map_id)
		battle_ui.visible = false
		visible = false
		return false

	board_controller.build_map(map_data)
	_layout_battlefield()
	_spawn_encounter_units(current_encounter)
	if not _validate_battle_setup():
		battle_ui.visible = false
		visible = false
		return false
	board_controller.queue_redraw()

	var phase: String = str(current_encounter.get("phase", "day"))
	turn_controller.set_phase(phase)
	_refresh_objective_progress()
	battle_ui.set_phase(phase)
	battle_ui.set_objective_context(_build_objective_text(), str(current_encounter.get("objective_description", "")), str(current_encounter.get("failure_hint", "")))
	battle_ui.clear_messages()
	battle_ui.set_undo_enabled(false)
	battle_ui.set_redo_enabled(false)
	battle_ui.close_pause_menu()
	var start_battle_message: String = _build_start_battle_message()
	battle_ui.set_message("战斗开始")
	battle_ui.set_help_text(start_battle_message, true)
	battle_ui.visible = true
	input_controller.update_hover(board_controller.world_to_grid(get_global_mouse_position()))
	reset_player_units_turn_state()
	battle_started = true
	RuntimeLog.write_log("battle", "battle ready", {"encounter_id": encounter_id, "player_units": get_units_by_faction(get_current_player_faction()).size(), "enemy_units": get_units_by_faction(get_current_enemy_faction()).size()})
	turn_controller.start_player_turn(get_current_player_faction())
	refresh_enemy_intents()
	refresh_ui_state()
	return true


func set_progression_tracking_enabled(enabled: bool) -> void:
	_progression_tracking_enabled = enabled


func is_progression_tracking_enabled() -> bool:
	return _progression_tracking_enabled


func _layout_battlefield() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var board_size: Vector2 = board_controller.get_board_pixel_size()
	battlefield_root.position = -board_size * 0.5
	battle_camera_controller.configure_view(viewport_size, board_size)


func register_movement_tween(tween: Tween) -> void:
	if tween == null:
		return
	_active_movement_tweens += 1
	tween.finished.connect(func() -> void:
		_active_movement_tweens = max(0, _active_movement_tweens - 1)
	, CONNECT_ONE_SHOT)


func is_movement_locked() -> bool:
	return _active_movement_tweens > 0


func push_undo_snapshot(reason: String) -> void:
	if not battle_started:
		return
	if turn_controller.current_side != get_current_player_faction():
		return
	var snapshot: Dictionary = _capture_battle_snapshot(reason)
	undo_history.append(snapshot)
	battle_ui.set_undo_enabled(true)
	redo_history.clear()
	battle_ui.set_redo_enabled(false)
	RuntimeLog.write_log("battle", "push undo snapshot", {"reason": reason, "count": undo_history.size()})


func can_undo_last_action() -> bool:
	return battle_started and turn_controller.current_side == get_current_player_faction() and not undo_history.is_empty()


func clear_undo_history() -> void:
	undo_history.clear()
	redo_history.clear()
	if battle_ui != null:
		battle_ui.set_undo_enabled(false)
		battle_ui.set_redo_enabled(false)


func undo_last_player_action() -> void:
	if not can_undo_last_action():
		battle_ui.set_message("当前没有可撤回的操作")
		battle_ui.set_undo_enabled(false)
		return
	var current_snapshot: Dictionary = _capture_battle_snapshot("redo")
	var snapshot: Dictionary = undo_history.pop_back()
	redo_history.append(current_snapshot)
	_restore_battle_snapshot(snapshot)
	battle_ui.set_undo_enabled(not undo_history.is_empty())
	battle_ui.set_redo_enabled(true)
	battle_ui.set_message("已撤回上一步操作")
	RuntimeLog.write_log("battle", "undo snapshot", {"remaining": undo_history.size(), "reason": str(snapshot.get("reason", ""))})


func can_redo_last_action() -> bool:
	return battle_started and turn_controller.current_side == get_current_player_faction() and not redo_history.is_empty()


func redo_last_player_action() -> void:
	if not can_redo_last_action():
		battle_ui.set_message("当前没有可恢复的操作")
		battle_ui.set_redo_enabled(false)
		return
	var current_snapshot: Dictionary = _capture_battle_snapshot("undo")
	var snapshot: Dictionary = redo_history.pop_back()
	undo_history.append(current_snapshot)
	_restore_battle_snapshot(snapshot)
	battle_ui.set_undo_enabled(true)
	battle_ui.set_redo_enabled(not redo_history.is_empty())
	battle_ui.set_message("已恢复上一步操作")
	RuntimeLog.write_log("battle", "redo snapshot", {"remaining": redo_history.size(), "reason": str(snapshot.get("reason", ""))})


func _restore_battle_snapshot(snapshot: Dictionary) -> void:
	input_controller.clear_selection()
	_clear_existing_units()
	terrain_manager.active_terrain = snapshot.get("terrain", {}).duplicate(true)
	objective_progress = int(snapshot.get("objective_progress", 0))
	for unit_state in snapshot.get("units", []):
		var unit_id: String = str(unit_state.get("unit_id", ""))
		var pos_data: Array = unit_state.get("grid_pos", [0, 0])
		var cell: Vector2i = Vector2i(int(pos_data[0]), int(pos_data[1]))
		_spawn_unit(unit_id, cell)
		var restored_unit: BattleUnit = get_unit_at_cell(cell)
		if restored_unit == null:
			continue
		restored_unit.current_hp = int(unit_state.get("current_hp", restored_unit.current_hp))
		restored_unit.max_action_points = int(unit_state.get("max_action_points", restored_unit.get_max_action_points()))
		restored_unit.action_points = int(unit_state.get("action_points", restored_unit.max_action_points))
		restored_unit.has_moved = bool(unit_state.get("has_moved", false))
		restored_unit.move_points_remaining = int(unit_state.get("move_points_remaining", restored_unit.get_move()))
		restored_unit.statuses = unit_state.get("statuses", {}).duplicate(true)
		restored_unit.position = board_controller.grid_to_world(cell)
		restored_unit.hp_label.text = "HP %d" % restored_unit.current_hp
		restored_unit._update_turn_modulate()
	board_controller.queue_redraw()
	refresh_enemy_intents()
	refresh_ui_state()


func _capture_battle_snapshot(reason: String) -> Dictionary:
	var snapshot: Dictionary = {
		"reason": reason,
		"objective_progress": objective_progress,
		"terrain": terrain_manager.active_terrain.duplicate(true),
		"units": []
	}
	for unit in units:
		if not is_instance_valid(unit):
			continue
		snapshot["units"].append({
			"unit_id": unit.get_id(),
			"grid_pos": [unit.grid_pos.x, unit.grid_pos.y],
			"current_hp": unit.current_hp,
			"max_action_points": unit.max_action_points,
			"action_points": unit.action_points,
			"has_moved": unit.has_moved,
			"move_points_remaining": unit.move_points_remaining,
			"statuses": unit.statuses.duplicate(true)
		})
	return snapshot


func _validate_battle_setup() -> bool:
	var player_units: Array[BattleUnit] = get_units_by_faction(get_current_player_faction())
	if player_units.is_empty():
		push_error("Battle setup failed: no player units for phase %s" % get_current_player_faction())
		battle_ui.show_result(false, "战斗初始化失败：没有生成玩家单位")
		return false
	var enemy_units: Array[BattleUnit] = get_units_by_faction(get_current_enemy_faction())
	if enemy_units.is_empty():
		push_error("Battle setup failed: no enemy units for phase %s" % get_current_enemy_faction())
		battle_ui.show_result(false, "战斗初始化失败：没有生成敌方单位")
		return false
	return true


func get_current_player_faction() -> String:
	return "human" if turn_controller.current_phase == "day" else "mutant"


func get_current_enemy_faction() -> String:
	return "mutant" if get_current_player_faction() == "human" else "human"


func _spawn_encounter_units(encounter_data: Dictionary) -> void:
	for item in encounter_data.get("player_units", []):
		_spawn_unit_from_entry(item)
	for item in encounter_data.get("enemy_units", []):
		_spawn_unit_from_entry(item)
	for item in encounter_data.get("neutral_units", []):
		_spawn_unit_from_entry(item)


func _spawn_unit_from_entry(item: Dictionary) -> void:
	var unit_id: String = str(item.get("unit_id", ""))
	var pos_data: Array = item.get("pos", [0, 0])
	if unit_id.is_empty():
		push_error("Encounter unit entry missing unit_id")
		return
	if pos_data.size() < 2:
		push_error("Encounter unit entry has invalid pos for %s" % unit_id)
		return
	var cell: Vector2i = Vector2i(int(pos_data[0]), int(pos_data[1]))
	_spawn_unit(unit_id, cell)


func _spawn_unit(unit_id: String, cell: Vector2i) -> void:
	if unit_id.is_empty():
		push_error("Tried to spawn unit with empty unit_id")
		return
	var unit_scene: PackedScene = load("res://scenes/units/unit_base.tscn")
	var unit: BattleUnit = unit_scene.instantiate()
	var unit_data: Dictionary = config_loader.load_unit(unit_id)
	if unit_data.is_empty():
		push_error("Failed to load unit data: %s" % unit_id)
		unit.queue_free()
		return
	units_root.add_child(unit)
	unit.setup(unit_data, cell)
	unit.position = board_controller.grid_to_world(cell)
	units.append(unit)
	RuntimeLog.write_log("battle", "spawn unit", {"unit_id": unit_id, "faction": unit.get_faction(), "cell": [cell.x, cell.y]})


func _clear_existing_units() -> void:
	for unit in units:
		if is_instance_valid(unit):
			unit.queue_free()
	units.clear()


func get_unit_at_cell(cell: Vector2i) -> BattleUnit:
	for unit in units:
		if is_instance_valid(unit) and unit.grid_pos == cell:
			return unit
	return null


func is_unit_in_attack_range(attacker: BattleUnit, target: BattleUnit) -> bool:
	if attacker == null or target == null:
		return false
	if not is_instance_valid(attacker) or not is_instance_valid(target):
		return false
	var attack_data: Dictionary = attacker.get_attack_data()
	var min_range: int = int(attack_data.get("range_min", 1))
	var max_range: int = int(attack_data.get("range_max", 1))
	var distance: int = board_controller.get_distance(attacker.grid_pos, target.grid_pos)
	return distance >= min_range and distance <= max_range


func get_overwatch_range() -> int:
	if config_loader != null:
		var overwatch_skill: Dictionary = config_loader.load_skill("skill_human_overwatch")
		if not overwatch_skill.is_empty():
			return max(1, int(overwatch_skill.get("range", 4)))
	return 4


func get_units_by_faction(faction: String) -> Array[BattleUnit]:
	var result: Array[BattleUnit] = []
	for unit in units:
		if is_instance_valid(unit) and unit.get_faction() == faction:
			result.append(unit)
	return result


func get_all_living_units() -> Array[BattleUnit]:
	var result: Array[BattleUnit] = []
	for unit in units:
		if is_instance_valid(unit) and unit.is_alive():
			result.append(unit)
	return result


func reset_player_units_turn_state() -> void:
	for unit in get_units_by_faction(get_current_player_faction()):
		unit.reset_turn()


func refresh_ui_state(selected_unit: BattleUnit = null) -> void:
	_refresh_objective_progress()
	var objective_text: String = _build_objective_text()
	battle_ui.set_turn_text(turn_controller.turn_number, turn_controller.current_side, objective_text, turn_controller.current_side == get_current_player_faction())
	battle_ui.set_objective_context(objective_text, str(current_encounter.get("objective_description", "")), str(current_encounter.get("failure_hint", "")))
	battle_ui.refresh_unit_panel(selected_unit, self)
	if input_controller != null:
		input_controller._refresh_hover_preview()


func try_end_player_turn_if_needed() -> void:
	if _is_battle_over():
		return
	for unit in get_units_by_faction(get_current_player_faction()):
		if unit.can_take_turn_action():
			return
	await start_enemy_phase()


func start_enemy_phase() -> void:
	var enemy_faction: String = get_current_enemy_faction()
	clear_undo_history()
	RuntimeLog.write_log("battle", "start enemy phase", {"faction": enemy_faction})
	turn_controller.start_enemy_turn(enemy_faction)
	await run_enemy_turn(enemy_faction)


func run_enemy_turn(enemy_faction: String) -> void:
	for unit in get_units_by_faction(enemy_faction):
		if not is_instance_valid(unit) or not unit.is_alive():
			continue
		var action: Dictionary = unit_ai.choose_action(unit, self)
		RuntimeLog.write_log("ai", "chosen action", {"unit": unit.get_id(), "type": str(action.get("type", "wait")), "target_cell": action.get("target_cell", null), "skill_id": str(action.get("skill_id", ""))})
		await _execute_ai_action(unit, action)
		if _is_battle_over():
			return

	terrain_manager.tick_terrains()
	_tick_all_statuses()
	_cleanup_dead_units()
	await _run_neutral_phase_if_needed()
	_refresh_objective_progress()
	if _is_battle_over():
		return
	reset_player_units_turn_state()
	turn_controller.advance_turn_counter()
	turn_controller.start_player_turn(get_current_player_faction())
	refresh_enemy_intents()
	refresh_ui_state()


func _execute_ai_action(unit: BattleUnit, action: Dictionary) -> void:
	var action_type: String = str(action.get("type", "wait"))
	match action_type:
		"move":
			var target_cell: Vector2i = action.get("target_cell", unit.grid_pos) as Vector2i
			if get_unit_at_cell(target_cell) == null or get_unit_at_cell(target_cell) == unit:
				var move_result: Dictionary = action_resolver.move_unit(unit, target_cell, {"movement_type": "move", "forced": false, "skip_after_action": true})
				await _await_movement_if_needed(move_result)
				if not is_instance_valid(unit) or not unit.is_alive():
					_cleanup_dead_units()
					return
				battle_ui.set_message("%s 正在移动" % unit.get_name_text())
				_trigger_overwatch_on_enemy_move(unit, target_cell)
				board_controller.queue_redraw()
		"attack":
			var target: BattleUnit = get_unit_at_cell(action.get("target_cell", unit.grid_pos) as Vector2i)
			if target != null:
				battle_ui.set_message("%s 攻击了 %s" % [unit.get_name_text(), target.get_name_text()])
				action_resolver.apply_basic_attack(unit, target)
		"skill":
			var skill_id: String = str(action.get("skill_id", ""))
			var skill_data: Dictionary = config_loader.load_skill(skill_id)
			var skill_target_cell: Vector2i = action.get("target_cell", unit.grid_pos) as Vector2i
			var skill_target: BattleUnit = get_unit_at_cell(skill_target_cell)
			battle_ui.set_message("%s 使用了 %s" % [unit.get_name_text(), skill_data.get("name", skill_id)])
			action_resolver.apply_skill(unit, skill_data, skill_target, skill_target_cell)
		_:
			pass
	if action_type == "move":
		if not is_instance_valid(unit) or not unit.is_alive():
			_cleanup_dead_units()
			return
		unit.mark_acted()
	RuntimeLog.write_log("ai", "action resolved", {"unit": unit.get_id(), "type": action_type, "ap": unit.action_points})
	_cleanup_dead_units()


func after_action(user: BattleUnit, target: BattleUnit = null) -> void:
	_cleanup_dead_units()
	board_controller.queue_redraw()
	var current_message: String = battle_ui.get_message_text()
	var keep_context_message: bool = current_message.find("使用了") != -1 or current_message.find("攻击了") != -1 or current_message.find("移动到") != -1 or current_message.find("触发") != -1
	if not keep_context_message and user != null and is_instance_valid(user):
		if target != null and is_instance_valid(target):
			battle_ui.set_message("%s 对 %s 完成行动" % [user.get_name_text(), target.get_name_text()])
		else:
			battle_ui.set_message("%s 完成行动" % user.get_name_text())
	refresh_ui_state(user)
	if user != null and is_instance_valid(user):
		RuntimeLog.write_log("battle", "after action", {"unit": user.get_id(), "moved": user.has_moved, "ap": user.action_points, "can_act": user.can_act()})
	if turn_controller.current_side == get_current_player_faction():
		refresh_enemy_intents()
	_check_objective_progress(target)
	_check_battle_end()


func refresh_enemy_intents() -> void:
	enemy_intents.clear()
	if not battle_started:
		board_controller.queue_redraw()
		return
	var enemy_faction: String = get_current_enemy_faction()
	for unit in get_units_by_faction(enemy_faction):
		if not is_instance_valid(unit) or not unit.is_alive():
			continue
		var action: Dictionary = unit_ai.choose_action(unit, self)
		enemy_intents[unit.get_id()] = action.duplicate(true)
	board_controller.queue_redraw()


func _cleanup_dead_units() -> void:
	var kept: Array[BattleUnit] = []
	for unit in units:
		if is_instance_valid(unit) and unit.is_alive():
			kept.append(unit)
	units = kept
	board_controller.queue_redraw()


func _tick_all_statuses() -> void:
	for unit in get_all_living_units():
		status_manager.tick_unit_statuses(unit)


func _run_neutral_phase_if_needed() -> void:
	var objective: Dictionary = current_encounter.get("objective", {})
	if str(objective.get("type", "")) != "escort_neutral_to_exit":
		return
	var exit_coords: Array = objective.get("exit_tile", [99, 99])
	if exit_coords.size() < 2:
		return
	var exit_tile: Vector2i = Vector2i(int(exit_coords[0]), int(exit_coords[1]))
	var moved_units: Array[String] = []
	for unit in get_all_living_units():
		if unit.get_faction() != "neutral":
			continue
		if unit.grid_pos == exit_tile:
			continue
		var next_cell: Vector2i = _choose_neutral_escape_step(unit, exit_tile)
		if next_cell == unit.grid_pos:
			continue
		var move_result: Dictionary = action_resolver.move_unit(unit, next_cell, {"movement_type": "escort", "forced": false, "skip_after_action": true})
		await _await_movement_if_needed(move_result)
		if not is_instance_valid(unit) or not unit.is_alive():
			continue
		moved_units.append("%s->(%d,%d)" % [unit.get_name_text(), next_cell.x, next_cell.y])
	if not moved_units.is_empty():
		battle_ui.set_message("平民正在撤离：%s" % ", ".join(moved_units))
	_refresh_objective_progress()
	_check_battle_end()


func _choose_neutral_escape_step(unit: BattleUnit, exit_tile: Vector2i) -> Vector2i:
	var best_cell: Vector2i = unit.grid_pos
	var best_score: int = 99999
	for cell in board_controller.get_neighbors(unit.grid_pos):
		if cell == exit_tile:
			return cell
		if not board_controller.is_walkable(cell):
			continue
		if get_unit_at_cell(cell) != null:
			continue
		var score: int = board_controller.get_distance(cell, exit_tile) * 10
		score += _get_neutral_risk(cell)
		if score < best_score:
			best_score = score
			best_cell = cell
	return best_cell


func _get_neutral_risk(cell: Vector2i) -> int:
	var risk: int = 0
	var terrain: Dictionary = terrain_manager.get_terrain_at(cell)
	match str(terrain.get("terrain_id", "")):
		"terrain_pollution":
			risk += 8
		"terrain_fire_zone":
			risk += 8
		"terrain_electric_trap":
			risk += 5
	for unit in get_units_by_faction("mutant"):
		if not is_instance_valid(unit) or not unit.is_alive():
			continue
		var distance: int = board_controller.get_distance(cell, unit.grid_pos)
		if distance <= 1:
			risk += 12
		elif distance == 2:
			risk += 5
	return risk


func _check_objective_progress(target: BattleUnit) -> void:
	_refresh_objective_progress()


func _refresh_objective_progress() -> void:
	var objective: Dictionary = current_encounter.get("objective", {})
	match str(objective.get("type", "")):
		"infect_targets":
			objective_progress = _count_critical_targets()
		"escort_neutral_to_exit":
			var exit_coords: Array = objective.get("exit_tile", [99, 99])
			var exit_tile: Vector2i = Vector2i(int(exit_coords[0]), int(exit_coords[1]))
			var escorted: int = 0
			for unit in get_all_living_units():
				if unit.get_faction() == "neutral" and unit.grid_pos == exit_tile:
					escorted += 1
			objective_progress = escorted
		"reach_core_with_mutant":
			var core_coords: Array = objective.get("core_tile", [99, 99])
			var core_tile: Vector2i = Vector2i(int(core_coords[0]), int(core_coords[1]))
			objective_progress = 0
			for unit in get_units_by_faction("mutant"):
				if unit.grid_pos == core_tile:
					objective_progress = 1
					break


func _count_critical_targets() -> int:
	var count: int = 0
	for unit in get_all_living_units():
		if unit.get_faction() == "human" or unit.get_faction() == "neutral":
			if infection_system.is_critical_infected(unit):
				count += 1
	return count


func _build_objective_text() -> String:
	var objective: Dictionary = current_encounter.get("objective", {})
	match objective.get("type", ""):
		"survive_turns":
			var fail_coords: Array = objective.get("fail_if_enemy_reaches_tile", [99, 99])
			return "守住核心区 %d / %d 回合｜失守点 (%d,%d)" % [min(max(turn_controller.turn_number - 1, 0), objective.get("value", 0)), objective.get("value", 0), int(fail_coords[0]), int(fail_coords[1])]
		"infect_targets":
			return "感染 %d / %d 名目标｜剩余 %d 回合" % [objective_progress, objective.get("value", 0), max(0, objective.get("turn_limit", 0) - turn_controller.turn_number + 1)]
		"escort_neutral_to_exit":
			var exit_coords: Array = objective.get("exit_tile", [99, 99])
			return "护送 %d / %d 名平民撤离｜出口 (%d,%d)" % [objective_progress, objective.get("value", 0), int(exit_coords[0]), int(exit_coords[1])]
		"reach_core_with_mutant":
			var core_coords: Array = objective.get("core_tile", [99, 99])
			return "让变异体突破核心 %d / %d｜核心 (%d,%d)" % [objective_progress, objective.get("value", 0), int(core_coords[0]), int(core_coords[1])]
		_:
			return current_encounter.get("objective_text", "完成当前目标")


func _build_start_battle_message() -> String:
	var objective_description: String = str(current_encounter.get("objective_description", "")).strip_edges()
	var failure_hint: String = str(current_encounter.get("failure_hint", "")).strip_edges()
	if not objective_description.is_empty() and not failure_hint.is_empty():
		return "%s %s" % [objective_description, failure_hint]
	if not objective_description.is_empty():
		return objective_description
	return _build_objective_text()


func build_debug_failure_message() -> String:
	var objective: Dictionary = current_encounter.get("objective", {})
	var objective_type: String = str(objective.get("type", ""))
	if objective_type == "survive_turns":
		var fail_coords: Array = objective.get("fail_if_enemy_reaches_tile", [99, 99])
		return "核心区域失守：变异体踏上了核心格 (%d,%d)" % [int(fail_coords[0]), int(fail_coords[1])]
	if objective_type == "infect_targets":
		return "夜晚时间耗尽：重度感染目标数未达到 %d" % int(objective.get("value", 0))
	if objective_type == "escort_neutral_to_exit":
		return "护送失败：平民尚未全部撤到出口"
	if objective_type == "reach_core_with_mutant":
		return "突破失败：尚未有变异体冲上核心格"
	return "调试失败：当前目标未完成"


func debug_force_objective_failure() -> void:
	if not battle_started or _is_battle_over():
		return
	_end_battle(false, build_debug_failure_message())


func _check_battle_end() -> void:
	if _is_battle_over():
		return
	_refresh_objective_progress()

	var objective: Dictionary = current_encounter.get("objective", {})
	var objective_type: String = str(objective.get("type", ""))
	if objective_type == "survive_turns":
		var fail_coords: Array = objective.get("fail_if_enemy_reaches_tile", [99, 99])
		var fail_cell: Vector2i = Vector2i(int(fail_coords[0]), int(fail_coords[1]))
		for enemy in get_units_by_faction("mutant"):
			if enemy.grid_pos == fail_cell:
				_end_battle(false, "核心区域失守：变异体踏上了核心格 (%d,%d)" % [fail_cell.x, fail_cell.y])
				return
		if turn_controller.turn_number > objective.get("value", 0) and turn_controller.current_side == get_current_player_faction():
			_end_battle(true, "白天防线守住了")
			return
	elif objective_type == "infect_targets":
		if objective_progress >= objective.get("value", 0):
			_end_battle(true, "感染扩散已经形成")
			return
		if turn_controller.turn_number > objective.get("turn_limit", 0):
			_end_battle(false, "夜晚时间耗尽：重度感染目标数未达到 %d" % int(objective.get("value", 0)))
			return
	elif objective_type == "escort_neutral_to_exit":
		var exit_coords: Array = objective.get("exit_tile", [99, 99])
		var exit_tile: Vector2i = Vector2i(int(exit_coords[0]), int(exit_coords[1]))
		var escorted: int = 0
		for unit in get_all_living_units():
			if unit.get_faction() == "neutral" and unit.grid_pos == exit_tile:
				escorted += 1
		if escorted >= objective.get("value", 0):
			_end_battle(true, "平民已成功撤离")
			return
		if get_units_by_faction("neutral").is_empty():
			_end_battle(false, "平民全部死亡")
			return
	elif objective_type == "reach_core_with_mutant":
		var core_coords: Array = objective.get("core_tile", [99, 99])
		var core_tile: Vector2i = Vector2i(int(core_coords[0]), int(core_coords[1]))
		for unit in get_units_by_faction("mutant"):
			if unit.grid_pos == core_tile:
				_end_battle(true, "突破已完成")
				return

	if get_units_by_faction(get_current_player_faction()).is_empty():
		_end_battle(false, "我方全灭：当前战术目标已无法继续完成")
		return

	if current_encounter.get("phase", "") == "night":
		var humans_left: Array[BattleUnit] = get_units_by_faction("human")
		if humans_left.is_empty():
			_end_battle(true, "守卫已被击垮")


func _is_battle_over() -> bool:
	return battle_ui.is_result_locked()


func _end_battle(victory: bool, message: String) -> void:
	var score_text: String = _build_battle_score(victory)
	var next_encounter_id: String = _campaign_service.get_next_encounter_id_for_encounter(_campaign_data, current_encounter_id)
	if victory and _progression_tracking_enabled:
		next_encounter_id = ProfileService.advance_campaign_on_victory(current_encounter_id, CAMPAIGN_ID)
	battle_ui.show_result(victory, message, score_text, victory and not next_encounter_id.is_empty())
	battle_ui.set_message(Loc.tr_text("ui.battle_outcome_line") % [Loc.tr_text("ui.result_victory") if victory else Loc.tr_text("ui.result_defeat"), message])
	RuntimeLog.write_log("battle", "battle ended", {"victory": victory, "message": message, "encounter_id": current_encounter_id})
	emit_signal("battle_finished", victory, current_encounter_id)


func _build_battle_score(victory: bool) -> String:
	if not victory:
		return Loc.tr_text("ui.score_c")
	var living_players: int = get_units_by_faction(get_current_player_faction()).size()
	if living_players >= 3:
		return Loc.tr_text("ui.score_s")
	if living_players == 2:
		return Loc.tr_text("ui.score_a")
	return Loc.tr_text("ui.score_b")


func _get_next_encounter_id() -> String:
	return _campaign_service.get_next_encounter_id_for_encounter(_campaign_data, current_encounter_id)


func _on_turn_changed(_turn_number: int, _side: String) -> void:
	if not battle_started:
		return
	var is_player_turn: bool = turn_controller.current_side == get_current_player_faction()
	refresh_ui_state()
	if _side == turn_controller.current_side:
		battle_ui.show_turn_banner(turn_controller.turn_number, turn_controller.current_side, _build_objective_text(), is_player_turn)
	battle_ui.set_message(Loc.tr_text("ui.turn_actor_line") % (Loc.tr_text("ui.side_human") if turn_controller.current_side == "human" else Loc.tr_text("ui.side_mutant")))
	battle_ui.set_help_text(_build_turn_help_text(), true)
	_check_battle_end()


func _build_turn_help_text() -> String:
	var objective_type: String = str(current_encounter.get("objective", {}).get("type", ""))
	if objective_type == "escort_neutral_to_exit":
		return Loc.tr_text("ui.turn_help_escort")
	if objective_type == "reach_core_with_mutant":
		return Loc.tr_text("ui.turn_help_core_break")
	if turn_controller.current_side == "human":
		return Loc.tr_text("ui.turn_help_human_default")
	return Loc.tr_text("ui.turn_help_mutant_default")


func _on_end_turn_requested() -> void:
	RuntimeLog.write_log("battle", "end turn requested")
	clear_undo_history()
	input_controller.clear_selection()
	for unit in get_units_by_faction(get_current_player_faction()):
		if unit.can_take_turn_action():
			unit.move_points_remaining = 0
			unit.has_moved = true
			unit.mark_acted()
	await try_end_player_turn_if_needed()


func _on_undo_requested() -> void:
	undo_last_player_action()


func _on_redo_requested() -> void:
	redo_last_player_action()


func _on_restart_requested() -> void:
	if current_encounter_id.is_empty():
		battle_ui.show_result(false, Loc.tr_text("ui.no_stage_restart"))
		battle_ui.set_message(Loc.tr_text("ui.enter_stage_first"))
		return
	RuntimeLog.write_log("battle", "restart requested", {"encounter_id": current_encounter_id})
	start_battle(current_encounter_id)


func _on_back_to_menu_requested() -> void:
	battle_started = false
	battle_ui.visible = false
	battle_ui.close_pause_menu()
	visible = false
	RuntimeLog.write_log("battle", "back to menu requested", {"encounter_id": current_encounter_id})
	emit_signal("battle_exited")


func _on_next_stage_requested() -> void:
	var next_encounter_id: String = _get_next_encounter_id()
	if next_encounter_id.is_empty():
		battle_ui.set_message(Loc.tr_text("ui.no_next_stage"))
		return
	var started: bool = start_battle(next_encounter_id)
	if started and _progression_tracking_enabled:
		ProfileService.set_last_played_encounter_id(next_encounter_id)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or battle_ui.is_result_locked():
		return
	if battle_camera_controller.handle_input(event):
		return
	if is_movement_locked():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if battle_ui.is_pause_menu_open():
			if event.keycode == KEY_ESCAPE:
				battle_ui.close_pause_menu()
			return
		if event.keycode == KEY_1:
			input_controller.handle_shortcut(0)
		elif event.keycode == KEY_2:
			input_controller.handle_shortcut(1)
		elif event.keycode == KEY_ESCAPE:
			if input_controller.selected_unit != null or not input_controller.selected_skill.is_empty():
				input_controller.clear_selection()
			else:
				battle_ui.toggle_pause_menu()
			return
	if event is InputEventMouseMotion:
		if battle_ui.is_pause_menu_open():
			return
		input_controller.update_hover(board_controller.world_to_grid(get_global_mouse_position()))
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if battle_ui.is_pause_menu_open():
			return
		var world_pos: Vector2 = get_global_mouse_position()
		var cell: Vector2i = board_controller.world_to_grid(world_pos)
		if not board_controller.is_inside(cell):
			return
		var unit: BattleUnit = get_unit_at_cell(cell)
		if unit != null:
			await input_controller.on_unit_clicked(unit)
		else:
			await input_controller.on_grid_clicked(cell)


func _await_movement_if_needed(move_result: Dictionary) -> void:
	var movement_tween: Variant = move_result.get("movement_tween", null)
	if movement_tween is Tween:
		await movement_tween.finished


func _on_skill_selected(skill_id: String) -> void:
	input_controller.select_skill_by_id(skill_id)


func _trigger_overwatch_on_enemy_move(moving_unit: BattleUnit, target_cell: Vector2i) -> void:
	if moving_unit == null or not is_instance_valid(moving_unit):
		return
	for unit in get_units_by_faction(get_current_player_faction()):
		if not is_instance_valid(unit):
			continue
		if not status_manager.has_status(unit, "status_overwatch_ready"):
			continue
		if board_controller.get_distance(unit.grid_pos, target_cell) > get_overwatch_range():
			continue
		status_manager.remove_status(unit, "status_overwatch_ready")
		var damage: int = max(1, int(unit.get_attack_data().get("damage", 1)))
		if status_manager.has_status(moving_unit, "status_tactical_mark"):
			damage += 1
			status_manager.remove_status(moving_unit, "status_tactical_mark")
		unit.play_attack_feedback(board_controller.grid_to_world(moving_unit.grid_pos))
		moving_unit.take_damage(damage)
		battle_ui.set_message(Loc.tr_text("ui.overwatch_hit_line") % [Loc.get_unit_name(unit.unit_data), Loc.get_unit_name(moving_unit.unit_data), damage])
		break
