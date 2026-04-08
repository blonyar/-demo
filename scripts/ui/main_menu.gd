extends Control
class_name MainMenuScreen


signal start_requested(encounter_id: String)
signal tutorial_demo_requested(tutorial_id: String)
signal quit_requested


@onready var main_panel: Panel = $Panel
@onready var level_select_panel: Panel = $LevelSelectPanel
@onready var tutorial_panel: Panel = $TutorialPanel
@onready var start_button: Button = $Panel/VBoxContainer/StartButton
@onready var continue_button: Button = $Panel/VBoxContainer/ContinueButton
@onready var tutorial_demo_button: Button = $Panel/VBoxContainer/TutorialDemoButton
@onready var settings_button: Button = $Panel/VBoxContainer/SettingsButton
@onready var start_day_button: Button = $LevelSelectPanel/VBoxContainer/StartDayButton
@onready var start_night_button: Button = $LevelSelectPanel/VBoxContainer/StartNightButton
@onready var start_day_two_button: Button = $LevelSelectPanel/VBoxContainer/StartDayTwoButton
@onready var start_night_two_button: Button = $LevelSelectPanel/VBoxContainer/StartNightTwoButton
@onready var back_to_main_button: Button = $LevelSelectPanel/VBoxContainer/BackToMainButton
@onready var tutorial_list: VBoxContainer = $TutorialPanel/VBoxContainer/TutorialList
@onready var tutorial_template_button: Button = $TutorialPanel/VBoxContainer/TutorialList/TutorialTemplateButton
@onready var tutorial_back_button: Button = $TutorialPanel/VBoxContainer/TutorialBackButton
@onready var quit_button: Button = $Panel/VBoxContainer/QuitButton
@onready var status_label: Label = $Panel/VBoxContainer/StatusLabel
@onready var level_status_label: Label = $LevelSelectPanel/VBoxContainer/LevelStatusLabel
@onready var level_preview_label: Label = $LevelSelectPanel/VBoxContainer/LevelPreviewLabel
@onready var tutorial_status_label: Label = $TutorialPanel/VBoxContainer/TutorialStatusLabel

var last_selected_encounter_id: String = ""
var _tutorial_loader: ConfigLoader
var _tutorial_entries: Array[Dictionary] = []
var _tutorial_buttons: Array[Button] = []


func _ready() -> void:
	_tutorial_loader = ConfigLoader.new()
	add_child(_tutorial_loader)
	start_button.pressed.connect(_on_start_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	tutorial_demo_button.pressed.connect(_on_tutorial_demo_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	start_day_button.pressed.connect(func() -> void: emit_signal("start_requested", "encounter_day_01"))
	start_night_button.pressed.connect(func() -> void: emit_signal("start_requested", "encounter_night_01"))
	start_day_two_button.pressed.connect(func() -> void: emit_signal("start_requested", "encounter_day_02"))
	start_night_two_button.pressed.connect(func() -> void: emit_signal("start_requested", "encounter_night_02"))
	_bind_level_preview(start_day_button, "encounter_day_01")
	_bind_level_preview(start_night_button, "encounter_night_01")
	_bind_level_preview(start_day_two_button, "encounter_day_02")
	_bind_level_preview(start_night_two_button, "encounter_night_02")
	back_to_main_button.pressed.connect(_show_main_panel)
	tutorial_back_button.pressed.connect(_show_main_panel)
	quit_button.pressed.connect(func() -> void: emit_signal("quit_requested"))
	status_label.text = ""
	level_status_label.text = ""
	tutorial_status_label.text = ""
	_load_tutorial_entries()
	_rebuild_tutorial_buttons()
	_apply_localized_texts()
	_show_main_panel()


func _on_start_pressed() -> void:
	status_label.text = ""
	level_status_label.text = ""
	main_panel.visible = false
	level_select_panel.visible = true
	_show_level_preview("encounter_day_01")
	RuntimeLog.write_log("menu", "open level select")


func _on_continue_pressed() -> void:
	if last_selected_encounter_id.is_empty():
		status_label.text = "还没有进行中的关卡，请先选择开始游戏"
		RuntimeLog.write_log("menu", "continue failed", {"reason": "no_last_encounter"})
		return
	RuntimeLog.write_log("menu", "continue encounter", {"encounter_id": last_selected_encounter_id})
	emit_signal("start_requested", last_selected_encounter_id)


func _on_settings_pressed() -> void:
	status_label.text = "设置暂未接入，当前先优先打通首个可玩 Demo"
	RuntimeLog.write_log("menu", "open settings placeholder")


func _on_tutorial_demo_pressed() -> void:
	status_label.text = ""
	level_status_label.text = ""
	tutorial_status_label.text = ""
	main_panel.visible = false
	level_select_panel.visible = false
	tutorial_panel.visible = true
	RuntimeLog.write_log("menu", "open tutorial demo panel")


func _start_tutorial_demo_by_index(index: int) -> void:
	if index < 0 or index >= _tutorial_entries.size():
		tutorial_status_label.text = "教学条目缺失，请检查教程数据。"
		RuntimeLog.write_log("menu", "tutorial entry missing", {"index": index})
		return
	var tutorial_entry: Dictionary = _tutorial_entries[index]
	_start_tutorial_demo(tutorial_entry)


func _start_tutorial_demo(tutorial_entry: Dictionary) -> void:
	tutorial_status_label.text = ""
	main_panel.visible = false
	level_select_panel.visible = false
	tutorial_panel.visible = false
	RuntimeLog.write_log("menu", "open official tutorial demo", {"tutorial_id": str(tutorial_entry.get("id", "")), "encounter_id": str(tutorial_entry.get("encounter_id", "")), "script_name": str(tutorial_entry.get("script_name", ""))})
	emit_signal("tutorial_demo_requested", str(tutorial_entry.get("id", "")))


func _show_main_panel() -> void:
	main_panel.visible = true
	level_select_panel.visible = false
	tutorial_panel.visible = false
	level_status_label.text = ""
	tutorial_status_label.text = ""
	level_preview_label.text = ""
	RuntimeLog.write_log("menu", "show main panel")


func _load_tutorial_entries() -> void:
	_tutorial_entries.clear()
	var tutorial_index: Dictionary = _tutorial_loader.load_tutorial_index()
	for tutorial_id_variant in tutorial_index.get("items", []):
		var tutorial_id: String = str(tutorial_id_variant)
		if tutorial_id.is_empty():
			continue
		var tutorial_entry: Dictionary = _tutorial_loader.load_tutorial(tutorial_id)
		if tutorial_entry.is_empty():
			continue
		_tutorial_entries.append(tutorial_entry)


func _rebuild_tutorial_buttons() -> void:
	for button in _tutorial_buttons:
		if is_instance_valid(button):
			button.queue_free()
	_tutorial_buttons.clear()
	if tutorial_template_button != null:
		tutorial_template_button.visible = false
	for i in range(_tutorial_entries.size()):
		var tutorial_entry: Dictionary = _tutorial_entries[i]
		var button: Button = tutorial_template_button.duplicate() as Button
		button.visible = true
		button.text = _build_tutorial_button_text(tutorial_entry)
		button.tooltip_text = str(tutorial_entry.get("description", ""))
		tutorial_list.add_child(button)
		tutorial_list.move_child(button, tutorial_list.get_child_count() - 1)
		button.pressed.connect(func() -> void: _start_tutorial_demo_by_index(i))
		button.mouse_entered.connect(func() -> void: _show_tutorial_description(i))
		_tutorial_buttons.append(button)


func _show_tutorial_description(index: int) -> void:
	if index < 0 or index >= _tutorial_entries.size():
		return
	tutorial_status_label.text = _build_tutorial_description(_tutorial_entries[index])


func set_status_message(text: String) -> void:
	if level_select_panel.visible:
		level_status_label.text = text
	else:
		status_label.text = text
	if not text.is_empty():
		RuntimeLog.write_log("menu", "status message", {"text": text})


func remember_last_encounter(encounter_id: String) -> void:
	last_selected_encounter_id = encounter_id
	RuntimeLog.write_log("menu", "remember encounter", {"encounter_id": encounter_id})


func _apply_localized_texts() -> void:
	start_button.text = Loc.tr_text("ui.menu_start")
	continue_button.text = Loc.tr_text("ui.menu_continue")
	tutorial_demo_button.text = Loc.tr_text("ui.menu_tutorial_demo")
	settings_button.text = Loc.tr_text("ui.menu_settings")
	quit_button.text = Loc.tr_text("ui.menu_quit")
	start_day_button.text = Loc.tr_text("ui.day_01")
	start_night_button.text = Loc.tr_text("ui.night_01")
	start_day_two_button.text = Loc.tr_text("ui.day_02")
	start_night_two_button.text = Loc.tr_text("ui.night_02")
	back_to_main_button.text = Loc.tr_text("ui.menu_back")
	$LevelSelectPanel/VBoxContainer/LevelTitleLabel.text = Loc.tr_text("ui.menu_level_select")
	$LevelSelectPanel/VBoxContainer/LevelHintLabel.text = Loc.tr_text("ui.menu_level_hint")
	if level_select_panel.visible:
		_show_level_preview("encounter_day_01")
	for i in range(_tutorial_buttons.size()):
		if i < _tutorial_entries.size() and is_instance_valid(_tutorial_buttons[i]):
			_tutorial_buttons[i].text = _build_tutorial_button_text(_tutorial_entries[i])
			_tutorial_buttons[i].tooltip_text = str(_tutorial_entries[i].get("description", ""))
	tutorial_back_button.text = Loc.tr_text("ui.menu_back")
	$TutorialPanel/VBoxContainer/TutorialTitleLabel.text = Loc.tr_text("ui.menu_tutorial_title")
	$TutorialPanel/VBoxContainer/TutorialHintLabel.text = Loc.tr_text("ui.menu_tutorial_hint")
	if not _tutorial_entries.is_empty():
		_show_tutorial_description(0)


func _build_tutorial_button_text(tutorial_entry: Dictionary) -> String:
	var title: String = str(tutorial_entry.get("title", Loc.tr_text("ui.menu_tutorial_demo")))
	var difficulty: String = str(tutorial_entry.get("difficulty", "beginner"))
	var duration_text: String = str(tutorial_entry.get("duration_estimate", ""))
	if duration_text.is_empty():
		return "%s [%s]" % [title, difficulty]
	return "%s [%s · %s]" % [title, difficulty, duration_text]


func _build_tutorial_description(tutorial_entry: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append(str(tutorial_entry.get("description", "")))
	lines.append("分类：%s" % str(tutorial_entry.get("category", "mechanic")))
	lines.append("难度：%s" % str(tutorial_entry.get("difficulty", "beginner")))
	lines.append("预计时长：%s" % str(tutorial_entry.get("duration_estimate", "1-2分钟")))
	var concepts: Array = tutorial_entry.get("key_concepts", [])
	if not concepts.is_empty():
		lines.append("关键概念：%s" % " / ".join(PackedStringArray(concepts)))
	var prerequisites: Array = tutorial_entry.get("prerequisites", [])
	if not prerequisites.is_empty():
		lines.append("前置教程：%s" % " / ".join(PackedStringArray(prerequisites)))
	return "\n".join(lines)


func _bind_level_preview(button: Button, encounter_id: String) -> void:
	button.mouse_entered.connect(func() -> void: _show_level_preview(encounter_id))
	button.focus_entered.connect(func() -> void: _show_level_preview(encounter_id))


func _show_level_preview(encounter_id: String) -> void:
	var encounter_data: Dictionary = _tutorial_loader.load_encounter(encounter_id)
	if encounter_data.is_empty():
		level_preview_label.text = ""
		return
	var lines: Array[String] = []
	lines.append(str(encounter_data.get("name", encounter_id)))
	lines.append(str(encounter_data.get("objective_description", "")))
	lines.append(str(encounter_data.get("failure_hint", "")))
	level_preview_label.text = "\n".join(lines).strip_edges()
