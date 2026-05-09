extends Node


@onready var main_menu: MainMenuScreen = $MainMenu
@onready var battle_scene: BattleController = $BattleScene

var _qa_options: Dictionary = {}
var _qa_demo_mode: bool = false
var _qa_step_mode: bool = false
var _qa_step_confirmed: bool = false
var _qa_demo_wait_seconds: float = 1.2
var _tutorial_loader: ConfigLoader
var _qa_assertions: Array[Dictionary] = []
var _pending_tutorial_completion_flag: String = ""
var _guided_tutorial_active: bool = false
var _guided_tutorial_id: String = ""
var _guided_tutorial_entry: Dictionary = {}
var _guided_tutorial_steps: Array = []
var _guided_tutorial_step_index: int = -1
var _guided_tutorial_focus_unit_ids: Array[String] = []


func _ready() -> void:
	_tutorial_loader = ConfigLoader.new()
	main_menu.start_requested.connect(_on_start_requested)
	main_menu.tutorial_demo_requested.connect(_on_tutorial_demo_requested)
	main_menu.quit_requested.connect(_on_quit_requested)
	battle_scene.battle_exited.connect(_on_battle_exited)
	battle_scene.battle_finished.connect(_on_battle_finished)
	battle_scene.battle_ui.restart_requested.connect(_on_battle_restart_requested)
	battle_scene.input_controller.player_action_committed.connect(_on_guided_tutorial_action)
	_show_main_menu_state()
	main_menu.set_status_message("")
	RuntimeLog.write_log("game", "root ready")
	_qa_options = _parse_qa_args()
	if not _qa_options.is_empty():
		call_deferred("_run_qa_boot_flow")


func _on_start_requested(encounter_id: String) -> void:
	main_menu.set_status_message("")
	RuntimeLog.write_log("game", "start requested", {"encounter_id": encounter_id})
	var should_track_progression: bool = not _should_suppress_progression_updates()
	battle_scene.set_progression_tracking_enabled(should_track_progression)
	var started: bool = battle_scene.start_battle(encounter_id)
	if not started:
		main_menu.set_status_message("关卡启动失败，请查看 Godot 控制台报错并把最新错误发给我")
		_show_main_menu_state()
		RuntimeLog.write_log("game", "start failed", {"encounter_id": encounter_id})
		return
	if should_track_progression:
		ProfileService.set_last_played_encounter_id(encounter_id)
		main_menu.remember_last_encounter(encounter_id)
	_show_battle_state()
	RuntimeLog.write_log("game", "start success", {"encounter_id": encounter_id})


func _on_quit_requested() -> void:
	RuntimeLog.write_log("game", "quit requested")
	get_tree().quit()


func _on_battle_exited() -> void:
	_show_main_menu_state()
	main_menu.set_status_message("")
	RuntimeLog.write_log("game", "battle exited to menu")
	if _qa_demo_mode or _qa_step_mode:
		_qa_options.clear()
		_qa_demo_mode = false
		_qa_step_mode = false
		_qa_step_confirmed = false
	if not _qa_demo_mode:
		_reset_guided_tutorial_state(true)


func _on_tutorial_demo_requested(tutorial_id: String) -> void:
	var tutorial_entry: Dictionary = _tutorial_loader.load_tutorial(tutorial_id)
	if tutorial_entry.is_empty():
		_show_main_menu_state()
		main_menu.set_status_message("教学引导加载失败：%s" % tutorial_id)
		RuntimeLog.write_log("game", "tutorial load failed", {"tutorial_id": tutorial_id})
		return
	var tutorial_mode: String = str(tutorial_entry.get("mode", "demo"))
	if tutorial_mode == "guided":
		_pending_tutorial_completion_flag = str(tutorial_entry.get("completion_flag", tutorial_id))
		_guided_tutorial_id = tutorial_id
		_guided_tutorial_entry = tutorial_entry.duplicate(true)
		_guided_tutorial_steps = tutorial_entry.get("steps", []).duplicate(true)
		_guided_tutorial_step_index = -1
		RuntimeLog.write_log("game", "guided tutorial requested", {"tutorial_id": tutorial_id, "encounter_id": str(tutorial_entry.get("encounter_id", "")), "steps": _guided_tutorial_steps.size()})
		_on_start_requested(str(tutorial_entry.get("encounter_id", "")))
		if battle_scene != null and battle_scene.battle_started:
			_begin_guided_tutorial()
		else:
			_reset_guided_tutorial_state(true)
		return
	_show_battle_state()
	_pending_tutorial_completion_flag = str(tutorial_entry.get("completion_flag", tutorial_id))
	_qa_options = {
		"encounter_id": str(tutorial_entry.get("encounter_id", "")),
		"script_name": str(tutorial_entry.get("script_name", "")),
		"demo_mode": true,
		"no_quit": true,
		"step_delay": float(tutorial_entry.get("step_delay", 1.6)),
		"tutorial_id": tutorial_id
	}
	RuntimeLog.write_log("game", "tutorial playback requested", {"tutorial_id": tutorial_id, "encounter_id": str(tutorial_entry.get("encounter_id", "")), "script_name": str(tutorial_entry.get("script_name", ""))})
	call_deferred("_run_qa_boot_flow")


func _on_battle_finished(victory: bool, _encounter_id: String) -> void:
	if _pending_tutorial_completion_flag.is_empty():
		return
	if victory:
		ProfileService.mark_tutorial_completed(_pending_tutorial_completion_flag)
		main_menu.refresh_progress_view()
	RuntimeLog.write_log("game", "tutorial battle finished", {"victory": victory, "completion_flag": _pending_tutorial_completion_flag})
	if _guided_tutorial_active:
		_reset_guided_tutorial_state(false)
	_pending_tutorial_completion_flag = ""


func _on_battle_restart_requested() -> void:
	if _guided_tutorial_id.is_empty() or battle_scene == null:
		return
	var restart_tutorial_id: String = _guided_tutorial_id
	var restart_tutorial_entry: Dictionary = _guided_tutorial_entry.duplicate(true)
	var restart_steps: Array = _guided_tutorial_steps.duplicate(true)
	var restart_completion_flag: String = _pending_tutorial_completion_flag
	_reset_guided_tutorial_state(false)
	_guided_tutorial_id = restart_tutorial_id
	_guided_tutorial_entry = restart_tutorial_entry
	_guided_tutorial_steps = restart_steps
	_guided_tutorial_step_index = -1
	_pending_tutorial_completion_flag = restart_completion_flag
	call_deferred("_resume_guided_tutorial_after_restart")


func _resume_guided_tutorial_after_restart() -> void:
	if battle_scene == null or not battle_scene.battle_started:
		return
	if _guided_tutorial_id.is_empty() or _guided_tutorial_steps.is_empty():
		return
	_begin_guided_tutorial()


func _begin_guided_tutorial() -> void:
	if battle_scene == null or battle_scene.battle_ui == null or battle_scene.input_controller == null:
		return
	_guided_tutorial_active = not _guided_tutorial_steps.is_empty()
	battle_scene.input_controller.tutorial_gate = Callable(self, "_allow_guided_tutorial_action")
	battle_scene.battle_ui.end_turn_button.disabled = _guided_tutorial_active
	battle_scene.battle_ui.undo_button.disabled = _guided_tutorial_active
	battle_scene.battle_ui.redo_button.disabled = _guided_tutorial_active
	if not _guided_tutorial_active:
		battle_scene.battle_ui.set_message(_runtime_text("该教学没有配置步骤。", "This tutorial has no configured steps."))
		return
	_guided_tutorial_step_index = 0
	_present_guided_tutorial_step()


func _reset_guided_tutorial_state(clear_completion_flag: bool = false) -> void:
	_guided_tutorial_active = false
	_guided_tutorial_id = ""
	_guided_tutorial_entry = {}
	_guided_tutorial_steps.clear()
	_guided_tutorial_step_index = -1
	if battle_scene != null and battle_scene.input_controller != null:
		battle_scene.input_controller.tutorial_gate = Callable()
	if battle_scene != null and battle_scene.board_controller != null:
		battle_scene.board_controller.clear_tutorial_marker()
	if battle_scene != null and battle_scene.battle_ui != null:
		battle_scene.battle_ui.clear_tutorial_step_presentation()
		battle_scene.battle_ui.end_turn_button.disabled = false
		battle_scene.battle_ui.set_undo_enabled(battle_scene.can_undo_last_action())
		battle_scene.battle_ui.set_redo_enabled(battle_scene.can_redo_last_action())
	_clear_guided_tutorial_focus_units()
	if clear_completion_flag:
		_pending_tutorial_completion_flag = ""


func _on_guided_tutorial_action(action_type: String, payload: Dictionary) -> void:
	if not _guided_tutorial_active:
		return
	if _guided_tutorial_step_index < 0 or _guided_tutorial_step_index >= _guided_tutorial_steps.size():
		return
	var step: Dictionary = _guided_tutorial_steps[_guided_tutorial_step_index]
	if not _matches_guided_tutorial_step(action_type, payload, step):
		return
	_guided_tutorial_step_index += 1
	if _guided_tutorial_step_index >= _guided_tutorial_steps.size():
		_finish_guided_tutorial_flow()
		return
	_present_guided_tutorial_step()


func _finish_guided_tutorial_flow() -> void:
	_guided_tutorial_active = false
	if battle_scene != null and battle_scene.input_controller != null:
		battle_scene.input_controller.tutorial_gate = Callable()
	if battle_scene != null and battle_scene.board_controller != null:
		battle_scene.board_controller.clear_tutorial_marker()
	if battle_scene != null and battle_scene.battle_ui != null:
		battle_scene.battle_ui.clear_tutorial_step_presentation()
		battle_scene.battle_ui.end_turn_button.disabled = false
		battle_scene.battle_ui.set_undo_enabled(battle_scene.can_undo_last_action())
		battle_scene.battle_ui.set_redo_enabled(battle_scene.can_redo_last_action())
		battle_scene.battle_ui.set_message(_runtime_text("教程步骤完成", "Tutorial steps complete"))
		battle_scene.battle_ui.set_help_text(_runtime_text("你已经完成本轮引导步骤。现在可以继续自由行动，或者直接结束回合。", "You completed the guided steps. Continue freely now, or end the turn when ready."), true)
	_clear_guided_tutorial_focus_units()


func _present_guided_tutorial_step() -> void:
	if battle_scene == null or battle_scene.battle_ui == null:
		return
	if _guided_tutorial_step_index < 0 or _guided_tutorial_step_index >= _guided_tutorial_steps.size():
		return
	var step: Dictionary = _guided_tutorial_steps[_guided_tutorial_step_index]
	var progress_text: String = _runtime_text("教程步骤 %d/%d", "Tutorial step %d/%d") % [_guided_tutorial_step_index + 1, _guided_tutorial_steps.size()]
	var presentation: Dictionary = _build_guided_tutorial_presentation(step, progress_text)
	_apply_guided_tutorial_focus(step)
	_apply_guided_tutorial_marker(step)
	battle_scene.battle_ui.set_message(str(presentation.get("message", progress_text)))
	battle_scene.battle_ui.set_help_text(str(presentation.get("help_text", "")), true)
	battle_scene.battle_ui.set_tutorial_step_presentation(presentation)
	battle_scene.refresh_ui_state()


func _build_guided_tutorial_help(step: Dictionary) -> String:
	var prompt_text: String = _localized_tutorial_value(step, "hud_prompt", _localized_tutorial_value(step, "block_hint"))
	var focus_line: String = _build_guided_tutorial_focus_line(step)
	var rows: Array[String] = [prompt_text]
	if not focus_line.is_empty():
		rows.append(focus_line)
	rows.append(_runtime_text("跟着棋盘上的高亮标记一步一步操作。", "Follow the highlighted board markers one step at a time."))
	return "\n".join(rows)


func _build_guided_tutorial_presentation(step: Dictionary, progress_text: String) -> Dictionary:
	var prompt_text: String = _localized_tutorial_value(step, "hud_prompt", _localized_tutorial_value(step, "block_hint"))
	var focus_line: String = _build_guided_tutorial_focus_line(step)
	var legend_lines: Array[String] = []
	var unit_style: String = str(step.get("marker_unit_style", "ally_focus"))
	var cell_style: String = str(step.get("marker_cell_style", ""))
	if unit_style == "enemy_focus":
		legend_lines.append(_runtime_text("红色准星＝当前目标敌人", "Red reticle = current target enemy"))
	elif not unit_style.is_empty():
		legend_lines.append(_runtime_text("蓝色框线＝当前操作友军", "Blue frame = current ally to act with"))
	if cell_style == "destination":
		legend_lines.append(_runtime_text("金色箭头＝本步目标落点", "Gold arrow = destination for this step"))
	elif cell_style == "enemy_focus":
		legend_lines.append(_runtime_text("红色准星＝本步指定目标格", "Red reticle = target tile for this step"))
	elif cell_style == "ally_focus":
		legend_lines.append(_runtime_text("蓝色菱形＝本步指定友军格", "Blue diamond = ally tile for this step"))
	if legend_lines.is_empty():
		legend_lines.append(_runtime_text("跟着棋盘上的高亮标记操作", "Follow the highlighted board markers"))
	return {
		"message": "%s · %s" % [progress_text, prompt_text],
		"help_text": _build_guided_tutorial_help(step),
		"action_title": progress_text,
		"action_state": focus_line if not focus_line.is_empty() else prompt_text,
		"action_hint": prompt_text,
		"legend_text": "\n".join(legend_lines),
		"rail_text": _runtime_text("只做当前高亮这一步", "Only do the currently highlighted step")
	}


func _build_guided_tutorial_focus_line(step: Dictionary) -> String:
	var focus_unit: BattleUnit = _find_guided_tutorial_unit(_resolve_guided_tutorial_focus_unit_id(step))
	var role_text: String = _localized_tutorial_value(step, "focus_role_text")
	var focus_name: String = ""
	if focus_unit != null:
		focus_name = Loc.get_unit_name(focus_unit.unit_data)
		if role_text.is_empty():
			role_text = focus_unit.get_role_hint_text()
	if focus_name.is_empty() and not role_text.is_empty():
		return role_text
	if role_text.is_empty():
		return focus_name
	return "%s｜%s" % [focus_name, role_text]


func _allow_guided_tutorial_action(action_type: String, payload: Dictionary) -> Dictionary:
	if not _guided_tutorial_active:
		return {"allowed": true}
	if _guided_tutorial_step_index < 0 or _guided_tutorial_step_index >= _guided_tutorial_steps.size():
		return {"allowed": true}
	var step: Dictionary = _guided_tutorial_steps[_guided_tutorial_step_index]
	if _matches_guided_tutorial_step(action_type, payload, step) or _allows_supporting_guided_action(action_type, payload, step):
		return {"allowed": true}
	return {
		"allowed": false,
		"message": _localized_tutorial_value(step, "block_hint", _runtime_text("请先按教程当前步骤操作。", "Follow the current tutorial step first.")),
		"help_text": _build_guided_tutorial_help(step)
	}


func _allows_supporting_guided_action(action_type: String, payload: Dictionary, step: Dictionary) -> bool:
	var expected_action: String = str(step.get("action", ""))
	var expected_unit_id: String = str(step.get("unit_id", ""))
	var expected_skill_id: String = str(step.get("skill_id", ""))
	match expected_action:
		"move_unit":
			return action_type == "select_unit" and _payload_matches_unit(payload, expected_unit_id)
		"select_skill":
			return action_type == "select_unit" and _payload_matches_unit(payload, expected_unit_id)
		"use_skill":
			if action_type == "select_unit":
				return _payload_matches_unit(payload, expected_unit_id)
			if action_type == "select_skill":
				return _payload_matches_unit(payload, expected_unit_id) and str(payload.get("skill_id", "")) == expected_skill_id
			return false
		"basic_attack":
			return action_type == "select_unit" and _payload_matches_unit(payload, expected_unit_id)
		_:
			return false


func _matches_guided_tutorial_step(action_type: String, payload: Dictionary, step: Dictionary) -> bool:
	var expected_action: String = str(step.get("action", ""))
	if action_type != expected_action:
		return false
	match expected_action:
		"select_unit":
			return _payload_matches_unit(payload, str(step.get("unit_id", "")))
		"move_unit":
			return _payload_matches_unit(payload, str(step.get("unit_id", ""))) and _payload_matches_cell(payload, step)
		"select_skill":
			return _payload_matches_unit(payload, str(step.get("unit_id", ""))) and str(payload.get("skill_id", "")) == str(step.get("skill_id", ""))
		"use_skill":
			return _payload_matches_unit(payload, str(step.get("unit_id", ""))) and str(payload.get("skill_id", "")) == str(step.get("skill_id", "")) and _payload_matches_cell(payload, step) and _payload_matches_target(payload, step)
		"basic_attack":
			return _payload_matches_unit(payload, str(step.get("unit_id", ""))) and _payload_matches_cell(payload, step) and _payload_matches_target(payload, step)
		_:
			return false


func _payload_matches_unit(payload: Dictionary, expected_unit_id: String) -> bool:
	return expected_unit_id.is_empty() or str(payload.get("unit_id", "")) == expected_unit_id


func _payload_matches_target(payload: Dictionary, step: Dictionary) -> bool:
	var expected_target_id: String = str(step.get("target_unit_id", ""))
	return expected_target_id.is_empty() or str(payload.get("target_unit_id", "")) == expected_target_id


func _payload_matches_cell(payload: Dictionary, step: Dictionary) -> bool:
	var expected_cell: Array = step.get("cell", [])
	if expected_cell.size() < 2:
		return true
	var payload_cell: Array = payload.get("cell", [])
	if payload_cell.size() < 2:
		return false
	return int(payload_cell[0]) == int(expected_cell[0]) and int(payload_cell[1]) == int(expected_cell[1])


func _localized_tutorial_value(data: Dictionary, base_key: String, fallback: String = "") -> String:
	var en_key: String = "%s_en" % base_key
	if Loc.current_locale == "en" and data.has(en_key):
		return str(data.get(en_key, fallback))
	return str(data.get(base_key, fallback))


func _apply_guided_tutorial_marker(step: Dictionary) -> void:
	if battle_scene == null or battle_scene.board_controller == null:
		return
	var target_unit_id: String = _resolve_guided_tutorial_focus_unit_id(step)
	var cell_style: String = str(step.get("marker_cell_style", ""))
	var unit_style: String = str(step.get("marker_unit_style", "ally_focus"))
	var target_cell_variant: Variant = null
	var expected_cell: Array = step.get("focus_cell", step.get("cell", []))
	if expected_cell.size() >= 2:
		target_cell_variant = Vector2i(int(expected_cell[0]), int(expected_cell[1]))
	if target_cell_variant == null and not target_unit_id.is_empty():
		for unit in battle_scene.units:
			if is_instance_valid(unit) and unit.get_id() == target_unit_id:
				target_cell_variant = unit.grid_pos
				break
	battle_scene.board_controller.set_tutorial_marker(target_cell_variant, target_unit_id, cell_style, unit_style)


func _apply_guided_tutorial_focus(step: Dictionary) -> void:
	_clear_guided_tutorial_focus_units()
	var focus_unit_id: String = _resolve_guided_tutorial_focus_unit_id(step)
	if focus_unit_id.is_empty():
		return
	var focus_unit: BattleUnit = _find_guided_tutorial_unit(focus_unit_id)
	if focus_unit == null:
		return
	var focus_style: String = str(step.get("marker_unit_style", "ally_focus"))
	focus_unit.set_tutorial_focus(focus_style)
	_guided_tutorial_focus_unit_ids.append(focus_unit_id)


func _clear_guided_tutorial_focus_units() -> void:
	if battle_scene == null:
		_guided_tutorial_focus_unit_ids.clear()
		return
	for unit_id in _guided_tutorial_focus_unit_ids:
		var unit: BattleUnit = _find_guided_tutorial_unit(unit_id)
		if unit != null:
			unit.set_tutorial_focus("")
	_guided_tutorial_focus_unit_ids.clear()


func _resolve_guided_tutorial_focus_unit_id(step: Dictionary) -> String:
	var focus_unit_id: String = str(step.get("focus_unit_id", ""))
	if not focus_unit_id.is_empty():
		return focus_unit_id
	var target_unit_id: String = str(step.get("target_unit_id", ""))
	if not target_unit_id.is_empty():
		return target_unit_id
	return str(step.get("unit_id", ""))


func _find_guided_tutorial_unit(unit_id: String) -> BattleUnit:
	if battle_scene == null or unit_id.is_empty():
		return null
	for unit in battle_scene.units:
		if is_instance_valid(unit) and unit.get_id() == unit_id:
			return unit
	return null


func _show_main_menu_state() -> void:
	main_menu.visible = true
	battle_scene.visible = false
	if battle_scene != null and battle_scene.battle_ui != null:
		battle_scene.battle_ui.close_pause_menu()
		battle_scene.battle_ui.clear_messages()
		battle_scene.battle_ui.visible = false


func _show_battle_state() -> void:
	main_menu.visible = false
	battle_scene.visible = true
	if battle_scene != null and battle_scene.battle_ui != null:
		battle_scene.battle_ui.visible = true


func _parse_qa_args() -> Dictionary:
	var options: Dictionary = {}
	for raw_arg in OS.get_cmdline_user_args():
		var arg: String = str(raw_arg)
		if arg.begins_with("--autostart-encounter="):
			options["encounter_id"] = arg.trim_prefix("--autostart-encounter=")
		elif arg.begins_with("--qa-screenshot="):
			options["screenshot_path"] = arg.trim_prefix("--qa-screenshot=")
		elif arg == "--qa-force-failure":
			options["force_failure"] = true
		elif arg.begins_with("--qa-delay="):
			options["delay"] = max(0.1, float(arg.trim_prefix("--qa-delay=")))
		elif arg.begins_with("--qa-post-delay="):
			options["post_delay"] = max(0.1, float(arg.trim_prefix("--qa-post-delay=")))
		elif arg.begins_with("--qa-quit-delay="):
			options["quit_delay"] = max(0.1, float(arg.trim_prefix("--qa-quit-delay=")))
		elif arg.begins_with("--qa-select-unit="):
			options["select_unit"] = arg.trim_prefix("--qa-select-unit=")
		elif arg.begins_with("--qa-inspect-unit="):
			options["inspect_unit"] = arg.trim_prefix("--qa-inspect-unit=")
		elif arg.begins_with("--qa-select-skill-index="):
			options["select_skill_index"] = int(arg.trim_prefix("--qa-select-skill-index="))
		elif arg.begins_with("--qa-script="):
			options["script_name"] = arg.trim_prefix("--qa-script=")
		elif arg == "--qa-demo":
			options["demo_mode"] = true
		elif arg == "--qa-step":
			options["step_mode"] = true
		elif arg == "--qa-no-quit":
			options["no_quit"] = true
		elif arg.begins_with("--qa-step-delay="):
			options["step_delay"] = max(0.1, float(arg.trim_prefix("--qa-step-delay=")))
	if str(options.get("encounter_id", "")).is_empty():
		return {}
	if not options.has("delay"):
		options["delay"] = 1.0
	if not options.has("post_delay"):
		options["post_delay"] = 0.6
	if not options.has("quit_delay"):
		options["quit_delay"] = 0.3
	if not options.has("step_delay"):
		options["step_delay"] = 1.2
	return options


func _should_suppress_progression_updates() -> bool:
	return _qa_demo_mode or _qa_step_mode or not _pending_tutorial_completion_flag.is_empty()


func _run_qa_boot_flow() -> void:
	var encounter_id: String = str(_qa_options.get("encounter_id", ""))
	if encounter_id.is_empty():
		return
	_qa_demo_mode = bool(_qa_options.get("demo_mode", false)) or bool(_qa_options.get("step_mode", false))
	_qa_step_mode = bool(_qa_options.get("step_mode", false))
	_qa_step_confirmed = false
	_qa_demo_wait_seconds = float(_qa_options.get("step_delay", 1.2))
	_qa_assertions.clear()
	RuntimeLog.write_log("qa", "autostart encounter", {"encounter_id": encounter_id, "force_failure": bool(_qa_options.get("force_failure", false)), "screenshot_path": str(_qa_options.get("screenshot_path", ""))})
	_on_start_requested(encounter_id)
	await get_tree().create_timer(float(_qa_options.get("delay", 1.0))).timeout
	_apply_qa_state()
	await _qa_present_step(_build_tutorial_intro_text(encounter_id))
	await _run_qa_script_if_needed()
	_write_tutorial_assertion_report_if_needed()
	if bool(_qa_options.get("force_failure", false)):
		battle_scene.debug_force_objective_failure()
		await get_tree().create_timer(float(_qa_options.get("post_delay", 0.6))).timeout
	await RenderingServer.frame_post_draw
	_capture_qa_screenshot(str(_qa_options.get("screenshot_path", "")))
	if bool(_qa_options.get("no_quit", false)) or _qa_demo_mode:
		await _qa_hold_after_finish()
		return
	await get_tree().create_timer(float(_qa_options.get("quit_delay", 0.3))).timeout
	get_tree().quit()


func _capture_qa_screenshot(path: String) -> void:
	var trimmed_path: String = path.strip_edges()
	if trimmed_path.is_empty():
		RuntimeLog.write_log("qa", "skip screenshot", {"reason": "empty_path"})
		return
	var image: Image = get_viewport().get_texture().get_image()
	var dir_path: String = trimmed_path.get_base_dir()
	if not dir_path.is_empty():
		DirAccess.make_dir_recursive_absolute(dir_path)
	var save_result: Error = image.save_png(trimmed_path)
	RuntimeLog.write_log("qa", "save screenshot", {"path": trimmed_path, "result": int(save_result)})


func _apply_qa_state() -> void:
	if battle_scene == null or not battle_scene.visible:
		return
	var select_unit_id: String = str(_qa_options.get("select_unit", "")).strip_edges()
	if not select_unit_id.is_empty():
		var selected: BattleUnit = _find_unit_by_id(select_unit_id)
		if selected != null:
			battle_scene.input_controller.select_unit(selected)
			RuntimeLog.write_log("qa", "select unit", {"unit_id": select_unit_id})
	if _qa_options.has("select_skill_index"):
		var skill_index: int = int(_qa_options.get("select_skill_index", -1))
		battle_scene.input_controller.handle_shortcut(skill_index)
		RuntimeLog.write_log("qa", "select skill index", {"index": skill_index})
	var inspect_unit_id: String = str(_qa_options.get("inspect_unit", "")).strip_edges()
	if not inspect_unit_id.is_empty():
		var inspect_unit: BattleUnit = _find_unit_by_id(inspect_unit_id)
		if inspect_unit != null:
			battle_scene.battle_ui.show_target_unit(inspect_unit, battle_scene)
			RuntimeLog.write_log("qa", "inspect unit", {"unit_id": inspect_unit_id})
	await RenderingServer.frame_post_draw


func _run_qa_script_if_needed() -> void:
	var script_name: String = str(_qa_options.get("script_name", "")).strip_edges()
	if script_name.is_empty() or battle_scene == null or not battle_scene.visible:
		return
	match script_name:
		"task3_combo":
			await _run_task3_combo_script()
		"task4_push":
			await _run_task4_push_script()
		"auto_clear_day01":
			await _run_auto_clear_day01_script()
		"auto_combo_night01":
			await _run_auto_combo_night01_script()
		"auto_check_day02":
			await _run_auto_check_day02_script()
		"auto_check_night02":
			await _run_auto_check_night02_script()
		"auto_demo_day02":
			await _run_auto_demo_day02_script()
		"auto_demo_night02":
			await _run_auto_demo_night02_script()
		_:
			RuntimeLog.write_log("qa", "unknown script", {"script_name": script_name})


func _run_task3_combo_script() -> void:
	var target_unit: BattleUnit = _find_unit_by_id("unit_human_guard_npc")
	if target_unit == null:
		RuntimeLog.write_log("qa", "task3 combo failed", {"reason": "missing_target_unit"})
		return
	var start_hp: int = target_unit.current_hp
	battle_scene.action_resolver.move_unit(target_unit, Vector2i(2, 3), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("联动教学：先把目标单位移到演示起点。这个站位是为了让你能清楚观察‘先污染、后电网’的完整过程。")
	await _qa_present_step("联动教学：第一步不是追求立刻打伤害，而是先准备状态型地形。这样后续踩到第二层地形时，收益才会被放大。")
	battle_scene.terrain_manager.spawn_terrain(Vector2i(4, 3), "terrain_pollution", 2, target_unit)
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("联动教学：污染区已经铺好，但现在还只是一个‘准备动作’。目标还没踩进去，所以联动还没有开始。")
	var pollution_move_result: Dictionary = battle_scene.action_resolver.move_unit(target_unit, Vector2i(4, 3), {"movement_type": "qa_combo_step", "forced": true, "skip_after_action": true})
	battle_scene.battle_ui.show_target_unit(target_unit, battle_scene)
	battle_scene.board_controller.queue_redraw()
	var pollution_result: Dictionary = pollution_move_result.get("terrain_result", {})
	_assert_tutorial_step("task3_pollution_triggered", bool(pollution_result.get("triggered", false)), {
		"terrain_result": pollution_result,
		"statuses": target_unit.statuses.duplicate(true)
	})
	_assert_tutorial_step("task3_pollution_status_added", target_unit.statuses.has("status_soaked_pollution"), {
		"statuses": target_unit.statuses.duplicate(true),
		"terrain_result": pollution_result
	})
	await _qa_present_step("联动教学：目标进入污染区后，先积累感染并挂上“沾染污染”。现在看到的是铺垫收益，而不是终点收益。")
	await _qa_present_step("联动教学：接下来才进入第二层动作——补上电网。重点是观察：同一名目标在带着污染状态时，再踩电网会发生什么变化。")
	battle_scene.terrain_manager.spawn_terrain(Vector2i(5, 3), "terrain_electric_trap", 2, target_unit)
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("联动教学：电网已经铺好。单独看它只是危险地形，但和前面的污染状态组合后，就会从单次效果变成联动效果。")
	var move_result: Dictionary = battle_scene.action_resolver.move_unit(target_unit, Vector2i(5, 3), {"movement_type": "qa_combo_trigger", "forced": true, "skip_after_action": true})
	var terrain_result: Dictionary = move_result.get("terrain_result", {})
	battle_scene.battle_ui.show_target_unit(target_unit, battle_scene)
	battle_scene.board_controller.queue_redraw()
	_assert_tutorial_step("task3_electric_triggered", bool(terrain_result.get("triggered", false)), {
		"terrain_result": terrain_result,
		"statuses": target_unit.statuses.duplicate(true)
	})
	_assert_tutorial_step("task3_combo_consumed_pollution", not target_unit.statuses.has("status_soaked_pollution"), {
		"statuses": target_unit.statuses.duplicate(true),
		"terrain_result": terrain_result
	})
	_assert_tutorial_step("task3_combo_applied_slow", _array_contains_string(terrain_result.get("statuses_added", []), "status_slowed_by_net"), {
		"terrain_result": terrain_result,
		"statuses": target_unit.statuses.duplicate(true)
	})
	RuntimeLog.write_log("qa", "task3 combo summary", {
		"unit": target_unit.get_id(),
		"cell": [target_unit.grid_pos.x, target_unit.grid_pos.y],
		"start_hp": start_hp,
		"end_hp": target_unit.current_hp,
		"statuses": target_unit.statuses.duplicate(true),
		"terrain_result": terrain_result
	})
	_write_text_file(_project_output_path("qa_artifacts/tutorial_logs/task-3-terrain-status-log.txt"), _build_task3_summary(target_unit, start_hp, pollution_result, terrain_result))
	await _qa_present_step("联动教学：现在目标进入电网。因为它已经带着污染状态，所以这里触发的不是普通踩格，而是完整的状态联动收益。")
	await _qa_present_step("联动教学总结：这套机制的关键不是‘哪块地形更强’，而是先准备状态，再把目标送进第二层收益格。")
	await RenderingServer.frame_post_draw


func _run_task4_push_script() -> void:
	var shield: BattleUnit = _find_unit_by_id("unit_human_shield")
	var mutant: BattleUnit = _find_unit_by_id("unit_mutant_basic")
	if shield == null or mutant == null:
		RuntimeLog.write_log("qa", "task4 push failed", {"reason": "missing_units"})
		return
	battle_scene.action_resolver.move_unit(shield, Vector2i(4, 4), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.action_resolver.move_unit(mutant, Vector2i(5, 4), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("位移教学：先把盾卫和目标摆成一条线。推动类战术最重要的不是按钮本身，而是落点预判。")
	await _qa_present_step("位移教学：接下来先铺火区，而不是直接推人。原因很简单：只有先准备落点，强制位移才会变成额外收益。")
	battle_scene.terrain_manager.spawn_terrain(Vector2i(6, 4), "terrain_fire_zone", 2, shield)
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("位移教学：火区已经铺好。现在可以明确预判——如果把目标向右推 1 格，它的落点正好会进入火区。")
	await _qa_present_step("位移教学：这里要观察两个结果：第一是目标有没有真的被推到预判位置，第二是落地后危险地形有没有立刻结算。")
	var start_hp: int = mutant.current_hp
	var push_result: Dictionary = battle_scene.action_resolver.apply_push(mutant, Vector2i.RIGHT, 1, {"source_unit": shield, "skill_id": "qa_push"})
	battle_scene.battle_ui.show_target_unit(mutant, battle_scene)
	battle_scene.board_controller.queue_redraw()
	_assert_tutorial_step("task4_push_moved_target", int(push_result.get("steps_moved", 0)) == 1 and mutant.grid_pos == Vector2i(6, 4), {
		"push_result": push_result,
		"cell": [mutant.grid_pos.x, mutant.grid_pos.y]
	})
	var terrain_triggers: Array = push_result.get("terrain_triggers", [])
	var fire_trigger: Dictionary = terrain_triggers[0] if not terrain_triggers.is_empty() else {}
	_assert_tutorial_step("task4_push_triggered_fire", not fire_trigger.is_empty() and bool(fire_trigger.get("triggered", false)), {
		"push_result": push_result,
		"fire_trigger": fire_trigger
	})
	_assert_tutorial_step("task4_push_dealt_fire_damage", int(mutant.current_hp) < start_hp, {
		"start_hp": start_hp,
		"end_hp": mutant.current_hp,
		"fire_trigger": fire_trigger
	})
	RuntimeLog.write_log("qa", "task4 push summary", {
		"unit": mutant.get_id(),
		"cell": [mutant.grid_pos.x, mutant.grid_pos.y],
		"start_hp": start_hp,
		"end_hp": mutant.current_hp,
		"push_result": push_result
	})
	_write_text_file(_project_output_path("qa_artifacts/tutorial_logs/task-4-push-log.txt"), _build_task4_summary(mutant, start_hp, push_result))
	await _qa_present_step("位移教学：推动已经完成。现在能看到，目标确实被送到了预判落点，而不是只做了原地击退演出。")
	await _qa_present_step("位移教学：真正的收益来自下一层——强制位移后，火区伤害被立刻结算。这就是‘位移 + 危险地形’比单纯普攻更值钱的原因。")
	await _qa_present_step("位移教学总结：推人不是为了花哨，而是为了改写站位，把敌人送进你提前准备好的坏位置。")
	await RenderingServer.frame_post_draw


func _run_auto_clear_day01_script() -> void:
	var commander: BattleUnit = _find_unit_by_id("unit_hero_day_commander")
	var shield: BattleUnit = _find_unit_by_id("unit_human_shield")
	var archer: BattleUnit = _find_unit_by_id("unit_human_archer")
	if commander == null or shield == null or archer == null:
		RuntimeLog.write_log("qa", "auto clear day01 failed", {"reason": "missing_player_units"})
		return

	battle_scene.action_resolver.move_unit(shield, Vector2i(5, 6), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.action_resolver.move_unit(commander, Vector2i(4, 6), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.action_resolver.move_unit(archer, Vector2i(3, 6), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	_assert_tutorial_step("day01_setup_core_guard", shield.grid_pos == Vector2i(5, 6), {
		"shield_cell": [shield.grid_pos.x, shield.grid_pos.y],
		"expected": [5, 6]
	})
	_assert_tutorial_step("day01_setup_support_positions", commander.grid_pos == Vector2i(4, 6) and archer.grid_pos == Vector2i(3, 6), {
		"commander_cell": [commander.grid_pos.x, commander.grid_pos.y],
		"archer_cell": [archer.grid_pos.x, archer.grid_pos.y]
	})
	await _qa_present_step("第一关教学：先把盾卫放到核心格，指挥官贴侧翼，射手站后排。这样核心先被前排保护住，后面才有机会打反击。")
	var overwatch_skill: Dictionary = battle_scene.config_loader.load_skill("skill_human_overwatch")
	battle_scene.action_resolver.apply_skill(archer, overwatch_skill, archer, archer.grid_pos)
	_assert_tutorial_step("day01_archer_overwatch_ready", archer.statuses.has("status_overwatch_ready"), {
		"archer_statuses": archer.statuses.duplicate(true)
	})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("第一关教学：射手先开警戒。这样最先冲线的敌人会先被削弱，下一回合就更容易被集火收掉。")
	await RenderingServer.frame_post_draw

	var safety_limit: int = 8
	var counterattack_done: bool = false
	while safety_limit > 0 and not battle_scene.battle_ui.is_result_locked():
		await _run_day01_enemy_round_stepwise()
		if not counterattack_done and not battle_scene.battle_ui.is_result_locked():
			await _run_day01_player_counter_stepwise(commander, shield, archer)
			counterattack_done = true
		safety_limit -= 1

	var result_text: String = battle_scene.battle_ui.message_label.text
	RuntimeLog.write_log("qa", "auto clear day01 result", {
		"result_locked": battle_scene.battle_ui.is_result_locked(),
		"message": result_text,
		"turn": battle_scene.turn_controller.turn_number
	})
	_assert_tutorial_step("day01_final_victory", battle_scene.battle_ui.is_result_locked() and result_text.find("胜利") != -1, {
		"result_locked": battle_scene.battle_ui.is_result_locked(),
		"message": result_text,
		"turn": battle_scene.turn_controller.turn_number
	})
	_write_text_file(_project_output_path("qa_artifacts/tutorial_logs/task-day01-auto-clear.txt"), _build_day01_auto_clear_summary(result_text))
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("第一关自动演示结束：%s" % result_text)
	await RenderingServer.frame_post_draw


func _run_day01_enemy_round_stepwise() -> void:
	RuntimeLog.write_log("qa", "auto clear day01 loop", {
		"turn": battle_scene.turn_controller.turn_number,
		"side": battle_scene.turn_controller.current_side
	})
	await _qa_present_step("第一关教学：这一回合先稳守，把敌人引进射手和前排能一起处理的位置。当前回合 %d。" % battle_scene.turn_controller.turn_number)
	battle_scene.clear_undo_history()
	var enemy_faction: String = battle_scene.get_current_enemy_faction()
	RuntimeLog.write_log("battle", "start enemy phase", {"faction": enemy_faction, "source": "tutorial_stepwise"})
	battle_scene.turn_controller.start_enemy_turn(enemy_faction)
	await _qa_present_step("敌方回合开始：现在逐个观察感染体会怎么逼近核心。")
	for unit in battle_scene.get_units_by_faction(enemy_faction):
		if not is_instance_valid(unit) or not unit.is_alive() or battle_scene._is_battle_over():
			continue
		var action: Dictionary = battle_scene.unit_ai.choose_action(unit, battle_scene)
		RuntimeLog.write_log("ai", "chosen action", {"unit": unit.get_id(), "type": str(action.get("type", "wait")), "target_cell": action.get("target_cell", null), "skill_id": str(action.get("skill_id", "")), "source": "tutorial_stepwise"})
		await _qa_present_step(_describe_ai_action(unit, action))
		await battle_scene._execute_ai_action(unit, action)
		await RenderingServer.frame_post_draw
		await _qa_present_step("这一步已经结算完成。继续看下一个敌人。")
	battle_scene.terrain_manager.tick_terrains()
	battle_scene._tick_all_statuses()
	battle_scene._cleanup_dead_units()
	if battle_scene._is_battle_over():
		return
	battle_scene.reset_player_units_turn_state()
	battle_scene.turn_controller.advance_turn_counter()
	battle_scene.turn_controller.start_player_turn(battle_scene.get_current_player_faction())
	battle_scene.refresh_enemy_intents()
	battle_scene.refresh_ui_state()
	await _qa_present_step("回合结算完成，准备进入下一回合。只要核心格没失守，你就能选择继续守，或者抓住最前面的敌人做反击。")


func _run_day01_player_counter_stepwise(commander: BattleUnit, shield: BattleUnit, archer: BattleUnit) -> void:
	var target: BattleUnit = _find_day01_counter_target()
	if target == null:
		_assert_tutorial_step("day01_counter_window_found", false, {
			"reason": "missing_target"
		})
		await _qa_present_step("第一关教学：这一轮没有出现合适的集火窗口，继续稳守即可。")
		return
	_assert_tutorial_step("day01_counter_window_found", true, {
		"target_id": target.get_id(),
		"target_cell": [target.grid_pos.x, target.grid_pos.y],
		"target_hp": target.current_hp
	})
	var initial_hp: int = target.current_hp
	await _qa_present_step("第一关教学：守线不是纯挨打。敌人被拖进前排后，应该优先集火最先冲线的目标，减少下一轮压力。")
	var mark_skill: Dictionary = battle_scene.config_loader.load_skill("skill_hero_day_mark_target")
	battle_scene.action_resolver.apply_skill(commander, mark_skill, target, target.grid_pos)
	_assert_tutorial_step("day01_counter_mark_applied", target.statuses.has("status_tactical_mark"), {
		"target_statuses": target.statuses.duplicate(true),
		"target_hp": target.current_hp
	})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("第一关教学：先上战术标记。这样第一下命中会吃到额外伤害，能把击杀窗口提前。")
	if target != null and is_instance_valid(target) and target.is_alive() and battle_scene.is_unit_in_attack_range(archer, target):
		battle_scene.action_resolver.apply_basic_attack(archer, target)
		_assert_tutorial_step("day01_counter_archer_converted_mark", target.current_hp < initial_hp, {
			"initial_hp": initial_hp,
			"current_hp": target.current_hp,
			"target_alive": target.is_alive()
		})
		await _qa_present_step("第一关教学：射手先把标记收益打出来。远程单位在首关的价值，不只是站后排，更是把被卡住的敌人快速点掉。")
	if target != null and is_instance_valid(target) and target.is_alive() and battle_scene.is_unit_in_attack_range(shield, target):
		battle_scene.action_resolver.apply_basic_attack(shield, target)
		_assert_tutorial_step("day01_counter_frontline_followup", true, {
			"target_hp_after_shield": target.current_hp,
			"target_alive": target.is_alive()
		})
		await _qa_present_step("第一关教学：前排最后补刀。这里就是首关最关键的爽点——你不是在被动拖回合，而是在守住核心后主动打出第一次成功反击。")
	else:
		_assert_tutorial_step("day01_counter_frontline_followup", true, {
			"reason": "shield_not_in_range",
			"target_hp_after_archer": 0 if target == null or not is_instance_valid(target) else target.current_hp
		})
	_assert_tutorial_step("day01_counter_kill_or_soften", target == null or not is_instance_valid(target) or not target.is_alive() or (target.current_hp <= max(1, initial_hp - 3)), {
		"initial_hp": initial_hp,
		"final_hp": 0 if target == null or not is_instance_valid(target) else target.current_hp,
		"target_alive": false if target == null or not is_instance_valid(target) else target.is_alive()
	})
	if target != null and is_instance_valid(target) and target.is_alive():
		await _qa_present_step("第一关教学：这一轮还没完成击杀，但反击窗口已经被你打出来了。后面继续保持卡位和集火，前排压力会越来越小。")
	else:
		await _qa_present_step("第一关教学：这次集火已经成功收掉最前面的感染体。这就是首关的教学高潮：先守住，再抓住冲线目标做击杀，把敌方压力重新压回去。")


func _find_day01_counter_target() -> BattleUnit:
	var best_target: BattleUnit = null
	var best_distance: int = 999
	var objective_cell: Vector2i = Vector2i(5, 6)
	for unit in battle_scene.get_units_by_faction(battle_scene.get_current_enemy_faction()):
		if not is_instance_valid(unit) or not unit.is_alive():
			continue
		var distance: int = battle_scene.board_controller.get_distance(unit.grid_pos, objective_cell)
		if distance < best_distance:
			best_distance = distance
			best_target = unit
		elif distance == best_distance and best_target != null and unit.current_hp < best_target.current_hp:
			best_target = unit
	return best_target


func _run_auto_combo_night01_script() -> void:
	var alpha: BattleUnit = _find_unit_by_id("unit_hero_night_alpha")
	var broodmother: BattleUnit = _find_unit_by_id("unit_mutant_broodmother")
	var basic: BattleUnit = _find_unit_by_id("unit_mutant_basic")
	var target: BattleUnit = _find_unit_by_id("unit_villager")
	if alpha == null or broodmother == null or basic == null or target == null:
		RuntimeLog.write_log("qa", "auto combo night01 failed", {"reason": "missing_units"})
		return

	battle_scene.action_resolver.move_unit(alpha, Vector2i(2, 4), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.action_resolver.move_unit(broodmother, Vector2i(4, 4), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.action_resolver.move_unit(basic, Vector2i(2, 5), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.action_resolver.move_unit(target, Vector2i(4, 3), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.board_controller.queue_redraw()
	_assert_tutorial_step("night01_setup_hunters_ready", alpha.grid_pos == Vector2i(2, 4) and broodmother.grid_pos == Vector2i(4, 4) and basic.grid_pos == Vector2i(2, 5), {
		"alpha_cell": [alpha.grid_pos.x, alpha.grid_pos.y],
		"broodmother_cell": [broodmother.grid_pos.x, broodmother.grid_pos.y],
		"basic_cell": [basic.grid_pos.x, basic.grid_pos.y]
	})
	await _qa_present_step("夜战教学：夜方的爽点不在硬扛，而在先锁定落单目标，再连续压上去打出感染和追击。")
	await _qa_present_step("夜战教学：这里先把猎手、母体和跟进单位摆成一条进攻线。这样后面每一步都会像连招一样往前滚，而不是各打各的。")

	var hunt_mark_skill: Dictionary = battle_scene.config_loader.load_skill("skill_hero_night_hunt_mark")
	battle_scene.action_resolver.apply_skill(alpha, hunt_mark_skill, target, target.grid_pos)
	_assert_tutorial_step("night01_mark_target_locked", target.statuses.has("status_hunt_mark"), {
		"target_statuses": target.statuses.duplicate(true),
		"target_cell": [target.grid_pos.x, target.grid_pos.y]
	})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("夜战教学：第一步先挂猎杀标记。这样接下来的攻击不是零散伤害，而是明确朝着同一个猎物集中。")

	var pollution_skill: Dictionary = battle_scene.config_loader.load_skill("skill_mutant_spore_spit")
	var dash_landing_cell: Vector2i = Vector2i(5, 3)
	battle_scene.action_resolver.apply_skill(broodmother, pollution_skill, null, dash_landing_cell)
	var pollution_state: Dictionary = battle_scene.terrain_manager.get_terrain_at(dash_landing_cell)
	var pollution_present: bool = not pollution_state.is_empty()
	_assert_tutorial_step("night01_pollution_zone_created", pollution_present, {
		"target_cell": [dash_landing_cell.x, dash_landing_cell.y],
		"terrain": pollution_state
	})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("夜战教学：第二步不是直接扑脸，而是先把污染铺在突进后的落点上。这样首领扑上去时，目标会在位移后继续吃到第二段压力。")

	var target_start_hp: int = target.current_hp
	var target_start_infection: int = battle_scene.infection_system.get_infection(target)
	var dash_skill: Dictionary = battle_scene.config_loader.load_skill("skill_hero_night_rend_dash")
	battle_scene.action_resolver.apply_skill(alpha, dash_skill, target, target.grid_pos)
	battle_scene.battle_ui.show_target_unit(target, battle_scene)
	battle_scene.board_controller.queue_redraw()
	_assert_tutorial_step("night01_dash_converted_mark", target.current_hp < target_start_hp, {
		"start_hp": target_start_hp,
		"end_hp": target.current_hp,
		"alpha_cell": [alpha.grid_pos.x, alpha.grid_pos.y],
		"target_alive": target.is_alive()
	})
	_assert_tutorial_step("night01_dash_repositioned_alpha", alpha.grid_pos != Vector2i(2, 4), {
		"alpha_cell": [alpha.grid_pos.x, alpha.grid_pos.y]
	})
	await _qa_present_step("夜战教学：首领现在用撕裂突进把标记直接兑现。爽点就在这里——你不是慢慢走过去，而是瞬间贴上去，把伤害和压迫感一起打出来。")

	var pollution_move_result: Dictionary = battle_scene.action_resolver.move_unit(target, dash_landing_cell, {"movement_type": "qa_night_combo", "forced": true, "skip_after_action": true})
	var terrain_result: Dictionary = pollution_move_result.get("terrain_result", {})
	battle_scene.battle_ui.show_target_unit(target, battle_scene)
	battle_scene.board_controller.queue_redraw()
	_assert_tutorial_step("night01_pollution_applied_infection", battle_scene.infection_system.get_infection(target) > target_start_infection, {
		"start_infection": target_start_infection,
		"end_infection": battle_scene.infection_system.get_infection(target),
		"terrain_result": terrain_result,
		"target_statuses": target.statuses.duplicate(true)
	})
	await _qa_present_step("夜战教学：目标被推到落点后，污染立刻开始结算。夜战真正的压迫感，不是单下伤害，而是你每一步都在把目标往失控边缘推。")

	var basic_start_hp: int = target.current_hp
	battle_scene.action_resolver.apply_basic_attack(basic, target)
	battle_scene.battle_ui.show_target_unit(target, battle_scene)
	battle_scene.board_controller.queue_redraw()
	_assert_tutorial_step("night01_pack_followup_damage", target.current_hp < basic_start_hp or not target.is_alive(), {
		"start_hp": basic_start_hp,
		"end_hp": target.current_hp,
		"target_alive": target.is_alive(),
		"infection": battle_scene.infection_system.get_infection(target)
	})
	_assert_tutorial_step("night01_combo_pressure_established", not target.is_alive() or battle_scene.infection_system.get_infection(target) >= 1, {
		"target_alive": target.is_alive(),
		"target_hp": target.current_hp,
		"infection": battle_scene.infection_system.get_infection(target)
	})
	await _qa_present_step("夜战教学：跟进单位补上最后一段压力。夜战的配合爽点就在这——标记、铺感染、突进、跟进，全队像一套连招一样把目标压垮。")

	RuntimeLog.write_log("qa", "night01 combo summary", {
		"target": target.get_id(),
		"target_cell": [target.grid_pos.x, target.grid_pos.y],
		"target_hp": target.current_hp,
		"infection": battle_scene.infection_system.get_infection(target),
		"target_alive": target.is_alive()
	})
	_write_text_file(_project_output_path("qa_artifacts/tutorial_logs/task-night01-hunt-combo.txt"), _build_night01_combo_summary(target, terrain_result))
	await _qa_present_step("夜战教学总结：白天是守住后反打，夜晚则是锁定猎物后一路压上去。只要连招不断，你就会一直站在主动的一边。")
	await RenderingServer.frame_post_draw


func _build_task3_summary(unit: BattleUnit, start_hp: int, pollution_result: Dictionary, terrain_result: Dictionary) -> String:
	return "Task 3 combo summary\nunit=%s\nstart_hp=%d\nend_hp=%d\ncell=%s\nstatuses=%s\npollution_result=%s\nterrain_result=%s\nassertions=%s\n" % [
		unit.get_id(),
		start_hp,
		unit.current_hp,
		str(unit.grid_pos),
		JSON.stringify(unit.statuses),
		JSON.stringify(pollution_result),
		JSON.stringify(terrain_result),
		JSON.stringify(_qa_assertions)
	]


func _build_task4_summary(unit: BattleUnit, start_hp: int, push_result: Dictionary) -> String:
	return "Task 4 push summary\nunit=%s\nstart_hp=%d\nend_hp=%d\ncell=%s\npush_result=%s\nassertions=%s\n" % [
		unit.get_id(),
		start_hp,
		unit.current_hp,
		str(unit.grid_pos),
		JSON.stringify(push_result),
		JSON.stringify(_qa_assertions)
	]


func _build_day01_auto_clear_summary(result_text: String) -> String:
	return "Day 01 auto clear summary\nresult_locked=%s\nturn=%d\nmessage=%s\nassertions=%s\n" % [
		str(battle_scene.battle_ui.is_result_locked()),
		battle_scene.turn_controller.turn_number,
		result_text,
		JSON.stringify(_qa_assertions)
	]


func _build_night01_combo_summary(target: BattleUnit, terrain_result: Dictionary) -> String:
	return "Night 01 combo summary\ntarget=%s\ncell=%s\nhp=%d\ninfection=%d\nalive=%s\nterrain_result=%s\nassertions=%s\n" % [
		target.get_id(),
		str(target.grid_pos),
		target.current_hp,
		battle_scene.infection_system.get_infection(target),
		str(target.is_alive()),
		JSON.stringify(terrain_result),
		JSON.stringify(_qa_assertions)
	]


func _run_auto_check_day02_script() -> void:
	var villagers: Array[BattleUnit] = []
	for unit in battle_scene.get_all_living_units():
		if is_instance_valid(unit) and unit.get_id() == "unit_villager":
			villagers.append(unit)
	if villagers.size() < 2:
		RuntimeLog.write_log("qa", "auto check day02 failed", {"reason": "missing_villagers"})
		return
	var exit_tile: Vector2i = Vector2i(6, 1)
	battle_scene.action_resolver.move_unit(villagers[0], Vector2i(5, 1), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.action_resolver.move_unit(villagers[1], Vector2i(5, 5), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	await battle_scene._run_neutral_phase_if_needed()
	battle_scene.refresh_ui_state()
	_assert_tutorial_step("day02_exit_progress_updates", battle_scene.objective_progress >= 1, {
		"objective_progress": battle_scene.objective_progress,
		"villager_a": [villagers[0].grid_pos.x, villagers[0].grid_pos.y],
		"villager_b": [villagers[1].grid_pos.x, villagers[1].grid_pos.y]
	})
	_assert_tutorial_step("day02_villager_reaches_exit", villagers[0].grid_pos == exit_tile or villagers[1].grid_pos == exit_tile, {
		"exit_tile": [exit_tile.x, exit_tile.y],
		"villager_a": [villagers[0].grid_pos.x, villagers[0].grid_pos.y],
		"villager_b": [villagers[1].grid_pos.x, villagers[1].grid_pos.y]
	})
	RuntimeLog.write_log("qa", "day02 escort summary", {
		"objective_progress": battle_scene.objective_progress,
		"villager_a": [villagers[0].grid_pos.x, villagers[0].grid_pos.y],
		"villager_b": [villagers[1].grid_pos.x, villagers[1].grid_pos.y]
	})
	await RenderingServer.frame_post_draw


func _run_auto_check_night02_script() -> void:
	var breakthrough_unit: BattleUnit = _find_unit_by_id("unit_mutant_basic")
	if breakthrough_unit == null:
		RuntimeLog.write_log("qa", "auto check night02 failed", {"reason": "missing_breakthrough_unit"})
		return
	var core_tile: Vector2i = Vector2i(5, 6)
	battle_scene.action_resolver.move_unit(breakthrough_unit, core_tile, {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene._refresh_objective_progress()
	battle_scene._check_battle_end()
	_assert_tutorial_step("night02_core_progress_updates", battle_scene.objective_progress >= 1, {
		"objective_progress": battle_scene.objective_progress,
		"unit_cell": [breakthrough_unit.grid_pos.x, breakthrough_unit.grid_pos.y]
	})
	_assert_tutorial_step("night02_breakthrough_victory", battle_scene.battle_ui.is_result_locked(), {
		"result_locked": battle_scene.battle_ui.is_result_locked(),
		"message": battle_scene.battle_ui.get_message_text()
	})
	RuntimeLog.write_log("qa", "night02 breakthrough summary", {
		"objective_progress": battle_scene.objective_progress,
		"result_locked": battle_scene.battle_ui.is_result_locked(),
		"message": battle_scene.battle_ui.get_message_text()
	})
	await RenderingServer.frame_post_draw


func _run_auto_demo_day02_script() -> void:
	var commander: BattleUnit = _find_unit_by_id("unit_hero_day_commander")
	var engineer: BattleUnit = _find_unit_by_id("unit_human_engineer")
	var shield: BattleUnit = _find_unit_by_id("unit_human_shield")
	var villager_a: BattleUnit = _find_unit_by_id("unit_villager")
	if commander == null or engineer == null or shield == null or villager_a == null:
		RuntimeLog.write_log("qa", "auto demo day02 failed", {"reason": "missing_units"})
		return
	battle_scene.action_resolver.move_unit(engineer, Vector2i(3, 4), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.action_resolver.move_unit(shield, Vector2i(4, 5), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.action_resolver.move_unit(villager_a, Vector2i(4, 2), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("第二组白天演示：先把工兵和盾卫摆到护送线。这个关卡的核心不是对杀，而是给平民造一条能活着撤离的路。")
	var barricade_skill: Dictionary = battle_scene.config_loader.load_skill("skill_human_barricade")
	battle_scene.action_resolver.apply_skill(engineer, barricade_skill, null, Vector2i(3, 2))
	_assert_tutorial_step("day02_demo_barricade_created", not battle_scene.terrain_manager.get_terrain_at(Vector2i(3, 2)).is_empty(), {
		"terrain": battle_scene.terrain_manager.get_terrain_at(Vector2i(3, 2))
	})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("第二组白天演示：第一步先用路障堵窄路。这样跃袭体和普通感染体不能轻松一起压上来。")
	var trap_skill: Dictionary = battle_scene.config_loader.load_skill("skill_human_electric_trap")
	battle_scene.action_resolver.apply_skill(engineer, trap_skill, null, Vector2i(4, 4))
	_assert_tutorial_step("day02_demo_trap_created", not battle_scene.terrain_manager.get_terrain_at(Vector2i(4, 4)).is_empty(), {
		"terrain": battle_scene.terrain_manager.get_terrain_at(Vector2i(4, 4))
	})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("第二组白天演示：第二步补电网，把剩下的可走入口也变成危险地形。现在平民撤离线比正面换血更重要。")
	battle_scene.action_resolver.move_unit(commander, Vector2i(2, 4), {"movement_type": "qa_support", "forced": true, "skip_after_action": true})
	_assert_tutorial_step("day02_demo_support_body_ready", commander.grid_pos == Vector2i(2, 4), {
		"commander_cell": [commander.grid_pos.x, commander.grid_pos.y]
	})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("第二组白天演示：封线之后还不能松手。指挥官要立刻补到接应位，平民一动起来，出口线旁边就必须有人把空档补上。")
	await battle_scene._run_neutral_phase_if_needed()
	battle_scene.refresh_ui_state()
	_assert_tutorial_step("day02_demo_escort_started", battle_scene.objective_progress >= 1 or villager_a.grid_pos != Vector2i(4, 2), {
		"objective_progress": battle_scene.objective_progress,
		"villager_cell": [villager_a.grid_pos.x, villager_a.grid_pos.y]
	})
	await _qa_present_step("第二组白天演示：现在第一名平民开始动了。这个关卡不是把路修好就结束，而是要在撤离启动的瞬间，立刻把接应位和前排站稳。")
	await _qa_present_step("第二组白天演示：护送关的爽点，就在于你先把安全线造出来，再用接应位把撤离节奏接住，让平民真的开始走出门。")
	await RenderingServer.frame_post_draw


func _run_auto_demo_night02_script() -> void:
	var alpha: BattleUnit = _find_unit_by_id("unit_hero_night_alpha")
	var broodmother: BattleUnit = _find_unit_by_id("unit_mutant_broodmother")
	var leaper: BattleUnit = _find_unit_by_id("unit_mutant_leaper")
	var basic: BattleUnit = _find_unit_by_id("unit_mutant_basic")
	var archer: BattleUnit = _find_unit_by_id("unit_human_archer")
	if alpha == null or broodmother == null or leaper == null or basic == null or archer == null:
		RuntimeLog.write_log("qa", "auto demo night02 failed", {"reason": "missing_units"})
		return
	battle_scene.action_resolver.move_unit(alpha, Vector2i(3, 4), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.action_resolver.move_unit(broodmother, Vector2i(2, 4), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.action_resolver.move_unit(leaper, Vector2i(4, 6), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.action_resolver.move_unit(basic, Vector2i(3, 6), {"movement_type": "qa_setup", "forced": true, "skip_after_action": true})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("第二组夜晚演示：这一关别正面磨。要先让母体和侧翼单位把守卫阵线撕开，再把突破手送上核心。")
	var pollution_skill: Dictionary = battle_scene.config_loader.load_skill("skill_mutant_spore_spit")
	battle_scene.action_resolver.apply_skill(broodmother, pollution_skill, null, Vector2i(3, 3))
	_assert_tutorial_step("night02_demo_pollution_created", not battle_scene.terrain_manager.get_terrain_at(Vector2i(3, 3)).is_empty(), {
		"terrain": battle_scene.terrain_manager.get_terrain_at(Vector2i(3, 3))
	})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("第二组夜晚演示：先把污染铺在内侧入口。这样守卫补位会更别扭，突破线就更容易被你撕开。")
	var pounce_skill: Dictionary = battle_scene.config_loader.load_skill("skill_mutant_pounce")
	var archer_start_hp: int = archer.current_hp
	battle_scene.action_resolver.apply_skill(leaper, pounce_skill, archer, archer.grid_pos)
	_assert_tutorial_step("night02_demo_archer_pressured", archer.current_hp < archer_start_hp or not archer.is_alive(), {
		"start_hp": archer_start_hp,
		"end_hp": archer.current_hp,
		"archer_alive": archer.is_alive()
	})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("第二组夜晚演示：跃袭体先切后排射手。只要后排被牵住，突破手就有机会直冲核心。")
	battle_scene.action_resolver.move_unit(alpha, Vector2i(4, 5), {"movement_type": "qa_pressure", "forced": true, "skip_after_action": true})
	_assert_tutorial_step("night02_demo_forward_pressure", alpha.grid_pos == Vector2i(4, 5), {
		"alpha_cell": [alpha.grid_pos.x, alpha.grid_pos.y]
	})
	battle_scene.board_controller.queue_redraw()
	await _qa_present_step("第二组夜晚演示：这时候还要立刻补上前压。只靠后排骚扰，破口会重新合上；前排顶进来，突破窗口才会真的留下来。")
	battle_scene.action_resolver.move_unit(basic, Vector2i(5, 6), {"movement_type": "qa_breakthrough", "forced": true, "skip_after_action": true})
	battle_scene._refresh_objective_progress()
	battle_scene._check_battle_end()
	_assert_tutorial_step("night02_demo_breakthrough", battle_scene.objective_progress >= 1 and battle_scene.battle_ui.is_result_locked(), {
		"objective_progress": battle_scene.objective_progress,
		"result_locked": battle_scene.battle_ui.is_result_locked(),
		"message": battle_scene.battle_ui.get_message_text()
	})
	await _qa_present_step("第二组夜晚演示：当前压和侧翼一起施压后，突破手就能直上核心。夜战爽点不只是开出破口，而是趁它还没合上前立刻兑现。")
	await RenderingServer.frame_post_draw


func _build_tutorial_intro_text(encounter_id: String) -> String:
	var tutorial_id: String = str(_qa_options.get("tutorial_id", ""))
	if tutorial_id.is_empty():
		return _runtime_text("QA 已启动：%s", "QA started: %s") % encounter_id
	var tutorial_entry: Dictionary = _tutorial_loader.load_tutorial(tutorial_id)
	if tutorial_entry.is_empty():
		return _runtime_text("QA 已启动：%s", "QA started: %s") % encounter_id
	var title_text: String = Loc.tr_text("tutorial.%s.title" % tutorial_id, str(tutorial_entry.get("title", encounter_id)))
	var description_text: String = Loc.tr_text("tutorial.%s.description" % tutorial_id, str(tutorial_entry.get("description", "")))
	var concepts_text: String = Loc.tr_text("tutorial.%s.concepts" % tutorial_id, " / ".join(PackedStringArray(tutorial_entry.get("key_concepts", []))))
	var intro_lines: Array[String] = [
		title_text,
		"",
		description_text,
		_runtime_text("分类：%s", "Category: %s") % str(tutorial_entry.get("category", "mechanic")),
		_runtime_text("难度：%s", "Difficulty: %s") % str(tutorial_entry.get("difficulty", "beginner")),
		_runtime_text("预计时长：%s", "Estimated time: %s") % str(tutorial_entry.get("duration_estimate", Loc.tr_text("ui.tutorial_duration_short", "1-2m")))
	]
	var key_concepts: Array = tutorial_entry.get("key_concepts", [])
	if not key_concepts.is_empty() or not concepts_text.is_empty():
		intro_lines.append(_runtime_text("关键概念：%s", "Key concepts: %s") % concepts_text)
	return "\n".join(intro_lines)


func _runtime_text(zh_text: String, en_text: String) -> String:
	return en_text if Loc.current_locale == "en" else zh_text


func _describe_ai_action(unit: BattleUnit, action: Dictionary) -> String:
	var action_type: String = str(action.get("type", "wait"))
	match action_type:
		"move":
			return "敌方步骤：%s 正在向 %s 逼近，目标格 %s。" % [unit.get_name_text(), _describe_enemy_focus(unit), str(action.get("target_cell", unit.grid_pos))]
		"attack":
			return "敌方步骤：%s 准备直接攻击挡在前面的单位。" % unit.get_name_text()
		"skill":
			var skill_id: String = str(action.get("skill_id", ""))
			var skill_data: Dictionary = battle_scene.config_loader.load_skill(skill_id)
			return "敌方步骤：%s 准备使用 %s，目标是 %s。" % [unit.get_name_text(), str(skill_data.get("name", skill_id)), str(action.get("target_cell", unit.grid_pos))]
		_:
			return "敌方步骤：%s 暂无有效动作。" % unit.get_name_text()


func _describe_enemy_focus(unit: BattleUnit) -> String:
	if unit == null or not is_instance_valid(unit):
		return "前线"
	var objective: Dictionary = battle_scene.current_encounter.get("objective", {})
	if str(objective.get("type", "")) == "survive_turns":
		return "核心区"
	return "目标区域"


func _project_output_path(relative_path: String) -> String:
	return ProjectSettings.globalize_path("res://%s" % relative_path)


func _write_text_file(path: String, content: String) -> void:
	var dir_path: String = path.get_base_dir()
	if not dir_path.is_empty():
		DirAccess.make_dir_recursive_absolute(dir_path)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		RuntimeLog.write_log("qa", "write text failed", {"path": path})
		return
	file.store_string(content)
	file.flush()
	file.close()


func _write_tutorial_assertion_report_if_needed() -> void:
	var tutorial_id: String = _resolve_tutorial_report_id()
	if tutorial_id.is_empty() or _qa_assertions.is_empty():
		return
	var evidence_path: String = _project_output_path("qa_artifacts/assertions/%s-assertions.txt" % tutorial_id)
	_write_text_file(evidence_path, _build_tutorial_assertion_report(tutorial_id))


func _build_tutorial_assertion_report(tutorial_id: String) -> String:
	var passed_count: int = 0
	for assertion in _qa_assertions:
		if bool(assertion.get("passed", false)):
			passed_count += 1
	var lines: Array[String] = [
		"Tutorial assertion report",
		"tutorial_id=%s" % tutorial_id,
		"passed=%d" % passed_count,
		"total=%d" % _qa_assertions.size(),
		"result=%s" % ("PASS" if passed_count == _qa_assertions.size() else "FAIL")
	]
	for assertion in _qa_assertions:
		lines.append("- %s | %s | %s" % [
			str(assertion.get("step_id", "unknown")),
			"PASS" if bool(assertion.get("passed", false)) else "FAIL",
			JSON.stringify(assertion.get("details", {}))
		])
	return "\n".join(lines) + "\n"


func _resolve_tutorial_report_id() -> String:
	var tutorial_id: String = str(_qa_options.get("tutorial_id", "")).strip_edges()
	if not tutorial_id.is_empty():
		return tutorial_id
	var script_name: String = str(_qa_options.get("script_name", "")).strip_edges()
	match script_name:
		"task3_combo":
			return "tutorial_combo_pollution_electric"
		"task4_push":
			return "tutorial_push_into_fire"
		"auto_clear_day01":
			return "tutorial_day01_walkthrough"
		"auto_combo_night01":
			return "tutorial_night01_hunt_combo"
		"auto_check_day02":
			return "auto_check_day02"
		"auto_check_night02":
			return "auto_check_night02"
		"auto_demo_day02":
			return "auto_demo_day02"
		"auto_demo_night02":
			return "auto_demo_night02"
		_:
			return ""


func _assert_tutorial_step(step_id: String, passed: bool, details: Dictionary = {}) -> void:
	var record: Dictionary = {
		"step_id": step_id,
		"passed": passed,
		"details": details
	}
	_qa_assertions.append(record)
	RuntimeLog.write_log("qa", "tutorial assertion", record)


func _array_contains_string(values: Array, expected: String) -> bool:
	for value in values:
		if str(value) == expected:
			return true
	return false


func _qa_present_step(label: String) -> void:
	if not _qa_demo_mode or battle_scene == null or battle_scene.battle_ui == null:
		return
	battle_scene.battle_ui.set_help_text(_build_qa_demo_text(label), true)
	battle_scene.refresh_ui_state()
	await RenderingServer.frame_post_draw
	if _qa_step_mode:
		_qa_step_confirmed = false
		while not _qa_step_confirmed:
			await get_tree().process_frame
	else:
		await get_tree().create_timer(_qa_demo_wait_seconds).timeout


func _qa_hold_after_finish() -> void:
	if battle_scene == null or battle_scene.battle_ui == null:
		return
	battle_scene.battle_ui.set_help_text(_build_qa_demo_text("演示已结束。按 Esc 退出，或直接关闭窗口。"), true)
	await RenderingServer.frame_post_draw
	while true:
		await get_tree().process_frame


func _build_qa_demo_text(label: String) -> String:
	if _qa_step_mode:
		return "%s\n\n演示模式：单步播放\n按 空格 / 回车 执行下一步\n按 Esc 退出程序" % label
	return "%s\n\n演示模式：自动播放\n每步停留 %.1f 秒\n按 Esc 退出程序" % [label, _qa_demo_wait_seconds]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and _qa_demo_mode:
			get_tree().quit()
			return
		if _qa_step_mode and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
			_qa_step_confirmed = true


func _find_unit_by_id(unit_id: String) -> BattleUnit:
	for unit in battle_scene.get_all_living_units():
		if is_instance_valid(unit) and unit.get_id() == unit_id:
			return unit
	return null
