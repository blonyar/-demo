extends Control
class_name MainMenuScreen


signal start_requested(encounter_id: String)
signal tutorial_demo_requested(tutorial_id: String)
signal quit_requested


@onready var main_panel: Panel = $Panel
@onready var hub_map_panel: Panel = $HubMapPanel
@onready var hub_info_label: Label = $HubMapPanel/HubMapFrame/HubInfoLabel
@onready var hub_back_button: Button = $HubMapPanel/HubMapFrame/HubBackButton
@onready var stage_day01_button: Button = $HubMapPanel/HubMapFrame/HubMapCanvas/StageDay01Button
@onready var stage_night01_button: Button = $HubMapPanel/HubMapFrame/HubMapCanvas/StageNight01Button
@onready var stage_day02_button: Button = $HubMapPanel/HubMapFrame/HubMapCanvas/StageDay02Button
@onready var stage_night02_button: Button = $HubMapPanel/HubMapFrame/HubMapCanvas/StageNight02Button
@onready var tutorial_map_button: Button = $HubMapPanel/HubMapFrame/HubMapCanvas/TutorialMapButton
@onready var start_button: Button = $Panel/VBoxContainer/StartButton
@onready var continue_button: Button = $Panel/VBoxContainer/ContinueButton
@onready var tutorial_demo_button: Button = $Panel/VBoxContainer/TutorialDemoButton
@onready var settings_button: Button = $Panel/VBoxContainer/SettingsButton
@onready var quit_button: Button = $Panel/VBoxContainer/QuitButton
@onready var status_label: Label = $Panel/VBoxContainer/StatusLabel

var last_selected_encounter_id: String = ""
var _tutorial_loader: ConfigLoader
var _tutorial_entries: Array[Dictionary] = []


func _ready() -> void:
	_tutorial_loader = ConfigLoader.new()
	add_child(_tutorial_loader)
	start_button.pressed.connect(_on_start_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	tutorial_demo_button.pressed.connect(_on_tutorial_demo_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	stage_day01_button.pressed.connect(func() -> void: emit_signal("start_requested", "encounter_day_01"))
	stage_night01_button.pressed.connect(func() -> void: emit_signal("start_requested", "encounter_night_01"))
	stage_day02_button.pressed.connect(func() -> void: emit_signal("start_requested", "encounter_day_02"))
	stage_night02_button.pressed.connect(func() -> void: emit_signal("start_requested", "encounter_night_02"))
	tutorial_map_button.pressed.connect(_start_first_tutorial_demo)
	hub_back_button.pressed.connect(_show_main_panel)
	_bind_hub_entry(stage_day01_button, "encounter_day_01")
	_bind_hub_entry(stage_night01_button, "encounter_night_01")
	_bind_hub_entry(stage_day02_button, "encounter_day_02")
	_bind_hub_entry(stage_night02_button, "encounter_night_02")
	tutorial_map_button.mouse_entered.connect(func() -> void: _show_tutorial_preview())
	tutorial_map_button.focus_entered.connect(func() -> void: _show_tutorial_preview())
	quit_button.pressed.connect(func() -> void: emit_signal("quit_requested"))
	status_label.text = ""
	_load_tutorial_entries()
	_apply_localized_texts()
	_show_main_panel()


func _on_start_pressed() -> void:
	status_label.text = ""
	_show_hub_map("encounter_day_01")
	RuntimeLog.write_log("menu", "open hub map")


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
	_show_hub_map("")
	_show_tutorial_preview()
	RuntimeLog.write_log("menu", "open hub tutorial map")


func _start_tutorial_demo_by_index(index: int) -> void:
	if index < 0 or index >= _tutorial_entries.size():
		set_status_message("教学条目缺失，请检查教程数据。")
		RuntimeLog.write_log("menu", "tutorial entry missing", {"index": index})
		return
	var tutorial_entry: Dictionary = _tutorial_entries[index]
	_start_tutorial_demo(tutorial_entry)


func _start_tutorial_demo(tutorial_entry: Dictionary) -> void:
	status_label.text = ""
	main_panel.visible = false
	RuntimeLog.write_log("menu", "open official tutorial demo", {"tutorial_id": str(tutorial_entry.get("id", "")), "encounter_id": str(tutorial_entry.get("encounter_id", "")), "script_name": str(tutorial_entry.get("script_name", ""))})
	emit_signal("tutorial_demo_requested", str(tutorial_entry.get("id", "")))


func _show_main_panel() -> void:
	main_panel.visible = true
	hub_map_panel.visible = false
	hub_info_label.text = ""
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


func set_status_message(text: String) -> void:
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
	$HubMapPanel/HubMapFrame/HubTitleLabel.text = "行动地图"
	$HubMapPanel/HubMapFrame/HubHintLabel.text = "在地图上点位进入关卡或教学。先做白天，再做夜晚。"
	stage_day01_button.text = Loc.tr_text("ui.day_01")
	stage_night01_button.text = Loc.tr_text("ui.night_01")
	stage_day02_button.text = Loc.tr_text("ui.day_02")
	stage_night02_button.text = Loc.tr_text("ui.night_02")
	tutorial_map_button.text = Loc.tr_text("ui.menu_tutorial_demo")
	hub_back_button.text = Loc.tr_text("ui.menu_back")


func _show_hub_map(default_preview_id: String) -> void:
	main_panel.visible = false
	hub_map_panel.visible = true
	if default_preview_id.is_empty():
		hub_info_label.text = "把鼠标移到地图点位上查看目标，直接点击进入。"
	else:
		_show_hub_preview(default_preview_id)


func _bind_hub_entry(button: Button, encounter_id: String) -> void:
	button.mouse_entered.connect(func() -> void: _show_hub_preview(encounter_id))
	button.focus_entered.connect(func() -> void: _show_hub_preview(encounter_id))


func _show_hub_preview(encounter_id: String) -> void:
	var encounter_data: Dictionary = _tutorial_loader.load_encounter(encounter_id)
	if encounter_data.is_empty():
		hub_info_label.text = ""
		return
	var short_phase: String = "白天防守" if str(encounter_data.get("phase", "day")) == "day" else "夜晚感染"
	hub_info_label.text = "%s｜%s\n%s" % [str(encounter_data.get("name", encounter_id)), short_phase, str(encounter_data.get("objective_description", ""))]


func _show_tutorial_preview() -> void:
	hub_info_label.text = "教学演示点｜查看推荐打法，不再进旧文字页。后面这块会直接并进地图交互。"


func _start_first_tutorial_demo() -> void:
	if _tutorial_entries.is_empty():
		set_status_message("当前没有可用教学演示。")
		return
	_start_tutorial_demo(_tutorial_entries[0])
