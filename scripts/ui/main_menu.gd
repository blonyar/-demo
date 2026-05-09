extends Control
class_name MainMenuScreen


signal start_requested(encounter_id: String)
signal tutorial_demo_requested(tutorial_id: String)
signal quit_requested


const CAMPAIGN_ID: String = "campaign_ch1"
const HUB_TITLE_KEY: String = "ui.menu_hub_title"
const HUB_HINT_KEY: String = "ui.menu_hub_hint"
const HUB_DEFAULT_INFO_KEY: String = "ui.menu_hub_default_info"
const HUB_SETTINGS_SUMMARY_KEY: String = "ui.menu_settings_summary"
const HUB_TUTORIAL_EMPTY_KEY: String = "ui.menu_tutorial_empty"
const HUB_TUTORIAL_PREVIEW_FALLBACK_KEY: String = "ui.menu_tutorial_preview_fallback"
const AUDIO_BUS_KEYS: Array[String] = ["master", "music", "sfx"]
const COLOR_PANEL_FILL: Color = Color(0.09, 0.12, 0.18, 0.96)
const COLOR_PANEL_BORDER: Color = Color(0.34, 0.49, 0.72, 0.82)
const COLOR_CARD_FILL: Color = Color(0.06, 0.10, 0.16, 0.92)
const COLOR_PRIMARY_FILL: Color = Color(0.24, 0.34, 0.52, 0.96)
const COLOR_PRIMARY_BORDER: Color = Color(0.96, 0.76, 0.38, 0.88)
const COLOR_SECONDARY_FILL: Color = Color(0.12, 0.17, 0.26, 0.96)
const COLOR_SECONDARY_BORDER: Color = Color(0.42, 0.56, 0.78, 0.84)
const COLOR_STAGE_DAY: Color = Color(0.16, 0.28, 0.44, 0.96)
const COLOR_STAGE_NIGHT: Color = Color(0.10, 0.27, 0.21, 0.96)
const COLOR_STAGE_TUTORIAL: Color = Color(0.18, 0.19, 0.32, 0.96)
const COLOR_STAGE_LOCKED: Color = Color(0.18, 0.20, 0.24, 0.92)
const COLOR_TEXT_BRIGHT: Color = Color(0.95, 0.97, 1.0, 1.0)
const COLOR_TEXT_MUTED: Color = Color(0.78, 0.86, 0.96, 1.0)
const COLOR_TEXT_ACCENT: Color = Color(1.0, 0.92, 0.72, 1.0)

@onready var title_label: Label = $Panel/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $Panel/VBoxContainer/SubtitleLabel
@onready var menu_lead_label: Label = $Panel/VBoxContainer/MenuLeadLabel
@onready var main_panel: Panel = $Panel
@onready var hub_map_panel: Panel = $HubMapPanel
@onready var background_rect: ColorRect = $Background
@onready var glow_top_left: ColorRect = $GlowTopLeft
@onready var glow_bottom_right: ColorRect = $GlowBottomRight
@onready var hub_map_frame: Panel = $HubMapPanel/HubMapFrame
@onready var hub_title_label: Label = $HubMapPanel/HubMapFrame/HubTitleLabel
@onready var hub_hint_label: Label = $HubMapPanel/HubMapFrame/HubHintLabel
@onready var hub_map_canvas: ColorRect = $HubMapPanel/HubMapFrame/HubMapCanvas
@onready var map_section_day_label: Label = $HubMapPanel/HubMapFrame/HubMapCanvas/MapSectionDayLabel
@onready var map_section_night_label: Label = $HubMapPanel/HubMapFrame/HubMapCanvas/MapSectionNightLabel
@onready var hub_info_backing: ColorRect = $HubMapPanel/HubMapFrame/HubInfoBacking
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
@onready var settings_panel: Control = $SettingsPanel
@onready var settings_title_label: Label = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsHeader/SettingsTitleLabel
@onready var settings_close_button: Button = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsHeader/SettingsCloseButton
@onready var settings_summary_label: Label = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsSummaryLabel
@onready var locale_section_label: Label = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/LocaleSectionLabel
@onready var locale_label: Label = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/LocaleRow/LocaleLabel
@onready var locale_zh_button: Button = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/LocaleRow/LocaleZhButton
@onready var locale_en_button: Button = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/LocaleRow/LocaleEnButton
@onready var volume_section_label: Label = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/VolumeSectionLabel
@onready var master_label: Label = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/MasterRow/MasterLabel
@onready var master_slider: HSlider = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/MasterRow/MasterSlider
@onready var master_value_label: Label = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/MasterRow/MasterValueLabel
@onready var music_label: Label = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/MusicRow/MusicLabel
@onready var music_slider: HSlider = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/MusicRow/MusicSlider
@onready var music_value_label: Label = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/MusicRow/MusicValueLabel
@onready var sfx_label: Label = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/SfxRow/SfxLabel
@onready var sfx_slider: HSlider = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/SfxRow/SfxSlider
@onready var sfx_value_label: Label = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsCard/SettingsCardMargin/SettingsCardVBox/SfxRow/SfxValueLabel
@onready var settings_help_label: Label = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsHelpLabel
@onready var settings_back_button: Button = $SettingsPanel/SettingsFrame/SettingsMargin/SettingsVBox/SettingsBackButton

var last_selected_encounter_id: String = ""
var _tutorial_loader: ConfigLoader
var _tutorial_entries: Array[Dictionary] = []
var _campaign_data: Dictionary = {}
var _campaign_service: CampaignService = CampaignService.new()


func _ready() -> void:
	_tutorial_loader = ConfigLoader.new()
	start_button.pressed.connect(_on_start_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	tutorial_demo_button.pressed.connect(_on_tutorial_demo_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	stage_day01_button.pressed.connect(func() -> void: _request_stage_start("encounter_day_01"))
	stage_night01_button.pressed.connect(func() -> void: _request_stage_start("encounter_night_01"))
	stage_day02_button.pressed.connect(func() -> void: _request_stage_start("encounter_day_02"))
	stage_night02_button.pressed.connect(func() -> void: _request_stage_start("encounter_night_02"))
	tutorial_map_button.pressed.connect(_start_first_tutorial_demo)
	hub_back_button.pressed.connect(_show_main_panel)
	settings_close_button.pressed.connect(_close_settings_panel)
	settings_back_button.pressed.connect(_close_settings_panel)
	locale_zh_button.pressed.connect(func() -> void: _on_locale_selected("zh"))
	locale_en_button.pressed.connect(func() -> void: _on_locale_selected("en"))
	master_slider.value_changed.connect(func(value: float) -> void: _on_audio_slider_changed("master", value))
	music_slider.value_changed.connect(func(value: float) -> void: _on_audio_slider_changed("music", value))
	sfx_slider.value_changed.connect(func(value: float) -> void: _on_audio_slider_changed("sfx", value))
	_bind_hub_entry(stage_day01_button, "encounter_day_01")
	_bind_hub_entry(stage_night01_button, "encounter_night_01")
	_bind_hub_entry(stage_day02_button, "encounter_day_02")
	_bind_hub_entry(stage_night02_button, "encounter_night_02")
	tutorial_map_button.mouse_entered.connect(func() -> void: _show_tutorial_preview())
	tutorial_map_button.focus_entered.connect(func() -> void: _show_tutorial_preview())
	quit_button.pressed.connect(func() -> void: emit_signal("quit_requested"))
	status_label.text = ""
	_load_campaign_data()
	_load_tutorial_entries()
	_apply_saved_audio_settings()
	_apply_localized_texts()
	_apply_visual_style()
	_refresh_settings_from_profile()
	_refresh_progress_state()
	_show_main_panel()


func _unhandled_input(event: InputEvent) -> void:
	if settings_panel.visible and event.is_action_pressed("ui_cancel"):
		_close_settings_panel()
		get_viewport().set_input_as_handled()


func _on_start_pressed() -> void:
	status_label.text = ""
	_show_hub_map(_get_default_hub_preview_id())
	RuntimeLog.write_log("menu", "open hub map")


func _on_continue_pressed() -> void:
	var continue_encounter_id: String = ProfileService.get_last_played_encounter_id()
	if continue_encounter_id.is_empty():
		status_label.text = _menu_text("还没有进行中的关卡，请先选择开始游戏", "No active stage is available yet. Start a run first.")
		RuntimeLog.write_log("menu", "continue failed", {"reason": "no_last_encounter"})
		return
	if not ProfileService.is_encounter_unlocked(continue_encounter_id):
		status_label.text = _menu_text("当前存档中的继续关卡尚未解锁，请先从已开放关卡开始", "The saved continue target is no longer unlocked. Start from an unlocked stage instead.")
		RuntimeLog.write_log("menu", "continue failed", {"reason": "locked_last_encounter", "encounter_id": continue_encounter_id})
		return
	RuntimeLog.write_log("menu", "continue encounter", {"encounter_id": continue_encounter_id})
	emit_signal("start_requested", continue_encounter_id)


func _on_settings_pressed() -> void:
	status_label.text = ""
	_show_settings_panel()
	RuntimeLog.write_log("menu", "open settings panel")


func _on_tutorial_demo_pressed() -> void:
	status_label.text = ""
	_show_hub_map("")
	_show_tutorial_preview()
	RuntimeLog.write_log("menu", "open hub tutorial map")


func _start_tutorial_demo_by_index(index: int) -> void:
	if index < 0 or index >= _tutorial_entries.size():
		set_status_message(_menu_text("教学条目缺失，请检查教程数据。", "Tutorial entry is missing. Check the tutorial data."))
		RuntimeLog.write_log("menu", "tutorial entry missing", {"index": index})
		return
	var tutorial_entry: Dictionary = _tutorial_entries[index]
	_start_tutorial_demo(tutorial_entry)


func _start_tutorial_demo(tutorial_entry: Dictionary) -> void:
	status_label.text = ""
	main_panel.visible = false
	settings_panel.visible = false
	RuntimeLog.write_log("menu", "open official tutorial", {"tutorial_id": str(tutorial_entry.get("id", "")), "encounter_id": str(tutorial_entry.get("encounter_id", "")), "script_name": str(tutorial_entry.get("script_name", ""))})
	emit_signal("tutorial_demo_requested", str(tutorial_entry.get("id", "")))


func _show_main_panel() -> void:
	_refresh_progress_state()
	main_panel.visible = true
	hub_map_panel.visible = false
	settings_panel.visible = false
	hub_info_label.text = ""
	RuntimeLog.write_log("menu", "show main panel")


func refresh_progress_view() -> void:
	_refresh_progress_state()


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
		if not _is_tutorial_available(tutorial_entry):
			continue
		_tutorial_entries.append(tutorial_entry)


func set_status_message(text: String) -> void:
	status_label.text = text
	if not text.is_empty():
		RuntimeLog.write_log("menu", "status message", {"text": text})


func remember_last_encounter(encounter_id: String) -> void:
	last_selected_encounter_id = encounter_id
	RuntimeLog.write_log("menu", "remember encounter", {"encounter_id": encounter_id})
	_refresh_progress_state()


func _apply_localized_texts() -> void:
	title_label.text = "Status Chain Tactics"
	subtitle_label.text = _menu_text("白天守卫 / 夜晚感染", "Defend By Day / Infect By Night")
	menu_lead_label.text = _menu_text("在据点之间切换防守与感染。优先推进已开放节点，并根据地图卡片快速读取阶段目标。", "Switch between defense and infection across the hub. Push unlocked nodes first, and use the map cards to read each stage at a glance.")
	start_button.text = Loc.tr_text("ui.menu_start")
	continue_button.text = Loc.tr_text("ui.menu_continue")
	tutorial_demo_button.text = Loc.tr_text("ui.menu_tutorial_demo")
	settings_button.text = Loc.tr_text("ui.menu_settings")
	quit_button.text = Loc.tr_text("ui.menu_quit")
	hub_title_label.text = Loc.tr_text(HUB_TITLE_KEY)
	hub_hint_label.text = Loc.tr_text(HUB_HINT_KEY)
	map_section_day_label.text = _menu_text("白天路线", "DAY ROUTE")
	map_section_night_label.text = _menu_text("夜晚路线", "NIGHT ROUTE")
	stage_day01_button.text = Loc.tr_text("ui.day_01")
	stage_night01_button.text = Loc.tr_text("ui.night_01")
	stage_day02_button.text = Loc.tr_text("ui.day_02")
	stage_night02_button.text = Loc.tr_text("ui.night_02")
	tutorial_map_button.text = Loc.tr_text("ui.menu_tutorial_demo")
	hub_back_button.text = Loc.tr_text("ui.menu_back")
	settings_title_label.text = Loc.tr_text("ui.menu_settings")
	settings_close_button.text = _menu_text("关闭", "Close")
	settings_summary_label.text = Loc.tr_text(HUB_SETTINGS_SUMMARY_KEY)
	locale_section_label.text = _menu_text("语言", "Locale")
	locale_label.text = _menu_text("界面语言", "Interface Language")
	volume_section_label.text = _menu_text("音量", "Audio")
	master_label.text = _menu_text("总音量", "Master")
	music_label.text = _menu_text("音乐", "Music")
	sfx_label.text = _menu_text("音效", "SFX")
	settings_help_label.text = _menu_text("音量滑条会同步写入档案，并在存在对应音频总线时立即生效。正式按键和画质选项仍保留给后续迭代。", "Volume sliders write to the profile immediately and apply live when matching audio buses exist. Keybind and graphics options remain for a later pass.")
	settings_back_button.text = Loc.tr_text("ui.menu_back")
	_refresh_locale_buttons()
	_refresh_audio_value_labels()
	_refresh_stage_button_labels()


func _show_hub_map(default_preview_id: String) -> void:
	_refresh_progress_state()
	main_panel.visible = false
	hub_map_panel.visible = true
	settings_panel.visible = false
	if default_preview_id.is_empty():
		hub_info_label.text = Loc.tr_text(HUB_DEFAULT_INFO_KEY)
	else:
		_show_hub_preview(default_preview_id)


func _load_campaign_data() -> void:
	_campaign_data = _campaign_service.load_campaign(CAMPAIGN_ID)


func _refresh_progress_state() -> void:
	last_selected_encounter_id = ProfileService.get_last_played_encounter_id()
	_load_tutorial_entries()
	continue_button.disabled = last_selected_encounter_id.is_empty() or not ProfileService.is_encounter_unlocked(last_selected_encounter_id)
	_apply_stage_unlock_state()
	_refresh_stage_button_labels()
	_apply_visual_style()


func _apply_stage_unlock_state() -> void:
	var stage_buttons: Dictionary = {
		"encounter_day_01": stage_day01_button,
		"encounter_night_01": stage_night01_button,
		"encounter_day_02": stage_day02_button,
		"encounter_night_02": stage_night02_button
	}
	for encounter_id in stage_buttons.keys():
		var button: Button = stage_buttons[encounter_id]
		button.disabled = not ProfileService.is_encounter_unlocked(encounter_id)


func _get_default_hub_preview_id() -> String:
	if not last_selected_encounter_id.is_empty() and ProfileService.is_encounter_unlocked(last_selected_encounter_id):
		return last_selected_encounter_id
	for encounter_id in _campaign_service.get_ordered_encounter_ids(_campaign_data):
		if not encounter_id.is_empty() and ProfileService.is_encounter_unlocked(encounter_id):
			return encounter_id
	var start_encounter_id: String = _campaign_service.get_start_encounter_id(_campaign_data)
	if start_encounter_id.is_empty():
		return "encounter_day_01"
	return start_encounter_id


func _request_stage_start(encounter_id: String) -> void:
	if not ProfileService.is_encounter_unlocked(encounter_id):
		set_status_message(_menu_text("该关卡尚未解锁，请先完成上一关。", "That stage is still locked. Clear the previous stage first."))
		RuntimeLog.write_log("menu", "stage start blocked", {"encounter_id": encounter_id, "reason": "locked"})
		return
	status_label.text = ""
	emit_signal("start_requested", encounter_id)


func _bind_hub_entry(button: Button, encounter_id: String) -> void:
	button.mouse_entered.connect(func() -> void: _show_hub_preview(encounter_id))
	button.focus_entered.connect(func() -> void: _show_hub_preview(encounter_id))


func _show_hub_preview(encounter_id: String) -> void:
	var encounter_data: Dictionary = _tutorial_loader.load_encounter(encounter_id)
	if encounter_data.is_empty():
		hub_info_label.text = ""
		return
	var short_phase: String = Loc.tr_text("ui.phase_day") if str(encounter_data.get("phase", "day")) == "day" else Loc.tr_text("ui.phase_night")
	var encounter_name: String = Loc.tr_text("encounter.%s.name" % encounter_id, str(encounter_data.get("name", encounter_id)))
	var objective_text: String = Loc.tr_text("encounter.%s.objective_description" % encounter_id, str(encounter_data.get("objective_description", "")))
	var status_text: String = _menu_text("当前路径", "Current route") if encounter_id == last_selected_encounter_id else _menu_text("已开放", "Unlocked")
	hub_info_label.text = "%s  ·  %s\n%s\n%s" % [encounter_name, short_phase, objective_text, status_text]


func _show_tutorial_preview() -> void:
	if _tutorial_entries.is_empty():
		hub_info_label.text = Loc.tr_text(HUB_TUTORIAL_EMPTY_KEY)
		return
	var tutorial_entry: Dictionary = _tutorial_entries[0]
	var tutorial_id: String = str(tutorial_entry.get("id", ""))
	var concepts_text: String = Loc.tr_text("tutorial.%s.concepts" % tutorial_id, ", ".join(PackedStringArray(tutorial_entry.get("key_concepts", []))))
	if concepts_text.is_empty():
		concepts_text = Loc.tr_text(HUB_TUTORIAL_PREVIEW_FALLBACK_KEY)
	var completion_flag: String = str(tutorial_entry.get("completion_flag", str(tutorial_entry.get("id", ""))))
	var progress_text: String = Loc.tr_text("ui.tutorial_completed") if ProfileService.is_tutorial_completed(completion_flag) else Loc.tr_text("ui.tutorial_available")
	hub_info_label.text = "%s  ·  %s\n%s\n%s\n%s" % [
		Loc.tr_text("tutorial.%s.title" % tutorial_id, str(tutorial_entry.get("title", Loc.tr_text("ui.menu_tutorial_demo")))),
		str(tutorial_entry.get("duration_estimate", "")),
		Loc.tr_text("tutorial.%s.description" % tutorial_id, str(tutorial_entry.get("description", ""))),
		concepts_text,
		progress_text
	]


func _start_first_tutorial_demo() -> void:
	if _tutorial_entries.is_empty():
		set_status_message(Loc.tr_text(HUB_TUTORIAL_EMPTY_KEY))
		return
	_start_tutorial_demo(_tutorial_entries[0])


func _is_tutorial_available(tutorial_entry: Dictionary) -> bool:
	var encounter_id: String = str(tutorial_entry.get("encounter_id", ""))
	if not encounter_id.is_empty() and not ProfileService.is_encounter_unlocked(encounter_id):
		return false
	for prerequisite_variant in tutorial_entry.get("prerequisites", []):
		var prerequisite_id: String = str(prerequisite_variant)
		if prerequisite_id.is_empty():
			continue
		if not ProfileService.is_tutorial_completed(prerequisite_id):
			return false
	return true


func _show_settings_panel() -> void:
	_refresh_progress_state()
	main_panel.visible = true
	hub_map_panel.visible = false
	settings_panel.visible = true
	_refresh_settings_from_profile()
	settings_back_button.grab_focus()


func _close_settings_panel() -> void:
	settings_panel.visible = false
	status_label.text = ""
	settings_button.grab_focus()
	RuntimeLog.write_log("menu", "close settings panel")


func _refresh_settings_from_profile() -> void:
	var audio_settings: Dictionary = ProfileService.get_audio_settings()
	master_slider.value = float(audio_settings.get("master", 1.0))
	music_slider.value = float(audio_settings.get("music", 1.0))
	sfx_slider.value = float(audio_settings.get("sfx", 1.0))
	_refresh_locale_buttons()
	_refresh_audio_value_labels()


func _refresh_locale_buttons() -> void:
	var locale: String = _get_active_locale()
	locale_zh_button.disabled = locale == "zh"
	locale_en_button.disabled = locale == "en"
	locale_zh_button.text = "中文 ✓" if locale == "zh" else "中文"
	locale_en_button.text = "English ✓" if locale == "en" else "English"


func _refresh_audio_value_labels() -> void:
	master_value_label.text = _format_percent(master_slider.value)
	music_value_label.text = _format_percent(music_slider.value)
	sfx_value_label.text = _format_percent(sfx_slider.value)


func _on_locale_selected(locale: String) -> void:
	if _get_active_locale() == locale:
		return
	Loc.set_locale(locale)
	_apply_localized_texts()
	_refresh_progress_state()
	RuntimeLog.write_log("menu", "settings locale changed", {"locale": locale})


func _on_audio_slider_changed(bus_name: String, value: float) -> void:
	ProfileService.set_audio_setting(bus_name, value)
	_apply_audio_setting(bus_name, value)
	_refresh_audio_value_labels()


func _apply_saved_audio_settings() -> void:
	var audio_settings: Dictionary = ProfileService.get_audio_settings()
	for bus_name in AUDIO_BUS_KEYS:
		_apply_audio_setting(bus_name, float(audio_settings.get(bus_name, 1.0)))


func _apply_audio_setting(bus_name: String, value: float) -> void:
	var bus_index: int = _find_audio_bus_index(bus_name)
	if bus_index == -1:
		return
	var clamped_value: float = clampf(value, 0.0, 1.0)
	AudioServer.set_bus_mute(bus_index, clamped_value <= 0.001)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(clamped_value, 0.001)))


func _find_audio_bus_index(bus_name: String) -> int:
	var candidates: Array[String] = []
	match bus_name:
		"master":
			candidates = ["Master"]
		"music":
			candidates = ["Music"]
		"sfx":
			candidates = ["SFX", "Sfx"]
		_:
			candidates = [bus_name]
	for candidate in candidates:
		var bus_index: int = AudioServer.get_bus_index(candidate)
		if bus_index != -1:
			return bus_index
	return -1


func _get_active_locale() -> String:
	var locale: String = ProfileService.get_locale()
	if locale == "zh" or locale == "en":
		return locale
	if Loc.current_locale == "en":
		return "en"
	return "zh"


func _format_percent(value: float) -> String:
	return "%d%%" % int(round(clampf(value, 0.0, 1.0) * 100.0))


func _menu_text(zh_text: String, en_text: String) -> String:
	return en_text if _get_active_locale() == "en" else zh_text


func _apply_visual_style() -> void:
	background_rect.color = Color(0.04, 0.06, 0.10, 1.0)
	glow_top_left.color = Color(0.28, 0.46, 0.84, 0.20)
	glow_bottom_right.color = Color(0.18, 0.74, 0.46, 0.18)
	main_panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_PANEL_FILL, COLOR_PANEL_BORDER, 20, 22))
	hub_map_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.10, 0.15, 0.96), Color(0.32, 0.47, 0.68, 0.84), 18, 18))
	hub_map_canvas.color = Color(0.08, 0.12, 0.18, 0.96)
	hub_info_backing.color = COLOR_CARD_FILL
	title_label.add_theme_color_override("font_color", COLOR_TEXT_BRIGHT)
	subtitle_label.add_theme_color_override("font_color", Color(0.70, 0.86, 0.98, 1.0))
	menu_lead_label.add_theme_color_override("font_color", Color(0.80, 0.88, 0.96, 0.96))
	hub_title_label.add_theme_color_override("font_color", COLOR_TEXT_BRIGHT)
	hub_hint_label.add_theme_color_override("font_color", COLOR_TEXT_MUTED)
	hub_info_label.add_theme_color_override("font_color", COLOR_TEXT_BRIGHT)
	map_section_day_label.add_theme_color_override("font_color", Color(0.72, 0.88, 0.98, 1.0))
	map_section_night_label.add_theme_color_override("font_color", Color(0.70, 0.96, 0.82, 1.0))
	status_label.add_theme_color_override("font_color", Color(0.98, 0.56, 0.50, 1.0))
	_style_menu_button(start_button, COLOR_PRIMARY_FILL, COLOR_PRIMARY_BORDER, COLOR_TEXT_BRIGHT, true)
	_style_menu_button(continue_button, COLOR_SECONDARY_FILL, COLOR_SECONDARY_BORDER, COLOR_TEXT_BRIGHT)
	_style_menu_button(tutorial_demo_button, Color(0.15, 0.18, 0.31, 0.96), Color(0.56, 0.68, 0.92, 0.84), COLOR_TEXT_BRIGHT)
	_style_menu_button(settings_button, Color(0.12, 0.16, 0.22, 0.96), Color(0.34, 0.48, 0.66, 0.78), COLOR_TEXT_MUTED)
	_style_menu_button(quit_button, Color(0.16, 0.12, 0.14, 0.96), Color(0.54, 0.30, 0.34, 0.70), Color(1.0, 0.88, 0.88, 1.0))
	_style_menu_button(hub_back_button, Color(0.12, 0.16, 0.22, 0.96), Color(0.40, 0.54, 0.72, 0.84), COLOR_TEXT_BRIGHT)
	_style_menu_button(settings_close_button, Color(0.14, 0.18, 0.26, 0.96), Color(0.54, 0.68, 0.88, 0.82), COLOR_TEXT_BRIGHT)
	_style_menu_button(locale_zh_button, Color(0.14, 0.18, 0.26, 0.96), Color(0.54, 0.68, 0.88, 0.82), COLOR_TEXT_BRIGHT)
	_style_menu_button(locale_en_button, Color(0.14, 0.18, 0.26, 0.96), Color(0.54, 0.68, 0.88, 0.82), COLOR_TEXT_BRIGHT)
	_style_menu_button(settings_back_button, Color(0.12, 0.16, 0.22, 0.96), Color(0.40, 0.54, 0.72, 0.84), COLOR_TEXT_BRIGHT)
	master_slider.modulate = Color(0.86, 0.92, 1.0, 1.0)
	music_slider.modulate = Color(0.86, 0.92, 1.0, 1.0)
	sfx_slider.modulate = Color(0.86, 0.92, 1.0, 1.0)
	_style_stage_button(stage_day01_button, "encounter_day_01", COLOR_STAGE_DAY)
	_style_stage_button(stage_night01_button, "encounter_night_01", COLOR_STAGE_NIGHT)
	_style_stage_button(stage_day02_button, "encounter_day_02", COLOR_STAGE_DAY)
	_style_stage_button(stage_night02_button, "encounter_night_02", COLOR_STAGE_NIGHT)
	_style_tutorial_button()


func _style_menu_button(button: Button, fill: Color, border: Color, text_color: Color, emphasized: bool = false) -> void:
	button.add_theme_stylebox_override("normal", _make_button_style(fill, border, emphasized))
	button.add_theme_stylebox_override("hover", _make_button_style(fill.lightened(0.08), border.lightened(0.08), emphasized))
	button.add_theme_stylebox_override("pressed", _make_button_style(fill.darkened(0.08), border, emphasized))
	button.add_theme_stylebox_override("focus", _make_button_style(fill.lightened(0.10), COLOR_TEXT_ACCENT, emphasized))
	button.add_theme_stylebox_override("disabled", _make_button_style(fill.darkened(0.22), Color(border.r, border.g, border.b, 0.28), emphasized))
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_pressed_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_focus_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_disabled_color", Color(text_color.r, text_color.g, text_color.b, 0.48))


func _style_stage_button(button: Button, encounter_id: String, fill: Color) -> void:
	var is_locked: bool = not ProfileService.is_encounter_unlocked(encounter_id)
	var is_current: bool = encounter_id == last_selected_encounter_id and not encounter_id.is_empty()
	var resolved_fill: Color = COLOR_STAGE_LOCKED if is_locked else fill
	var border: Color = Color(0.52, 0.66, 0.84, 0.76)
	if is_locked:
		border = Color(0.42, 0.50, 0.60, 0.46)
	elif is_current:
		border = Color(0.94, 0.82, 0.52, 0.86)
	button.add_theme_stylebox_override("normal", _make_button_style(resolved_fill, border, true))
	button.add_theme_stylebox_override("hover", _make_button_style(resolved_fill.lightened(0.08), border.lightened(0.06), true))
	button.add_theme_stylebox_override("pressed", _make_button_style(resolved_fill.darkened(0.08), border, true))
	button.add_theme_stylebox_override("focus", _make_button_style(resolved_fill.lightened(0.10), COLOR_TEXT_ACCENT, true))
	button.add_theme_stylebox_override("disabled", _make_button_style(COLOR_STAGE_LOCKED, Color(0.34, 0.40, 0.48, 0.36), true))
	button.add_theme_color_override("font_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_hover_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_pressed_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_focus_color", COLOR_TEXT_BRIGHT)
	button.add_theme_color_override("font_disabled_color", Color(0.72, 0.78, 0.86, 0.54))
	button.add_theme_font_size_override("font_size", 13)


func _style_tutorial_button() -> void:
	tutorial_map_button.add_theme_stylebox_override("normal", _make_button_style(COLOR_STAGE_TUTORIAL, Color(0.76, 0.84, 0.98, 0.82), true))
	tutorial_map_button.add_theme_stylebox_override("hover", _make_button_style(COLOR_STAGE_TUTORIAL.lightened(0.08), Color(0.86, 0.90, 1.0, 0.92), true))
	tutorial_map_button.add_theme_stylebox_override("pressed", _make_button_style(COLOR_STAGE_TUTORIAL.darkened(0.08), Color(0.76, 0.84, 0.98, 0.82), true))
	tutorial_map_button.add_theme_stylebox_override("focus", _make_button_style(COLOR_STAGE_TUTORIAL.lightened(0.10), COLOR_TEXT_ACCENT, true))
	tutorial_map_button.add_theme_color_override("font_color", COLOR_TEXT_BRIGHT)
	tutorial_map_button.add_theme_color_override("font_hover_color", COLOR_TEXT_BRIGHT)
	tutorial_map_button.add_theme_color_override("font_pressed_color", COLOR_TEXT_BRIGHT)
	tutorial_map_button.add_theme_font_size_override("font_size", 13)


func _make_panel_style(fill: Color, border: Color, radius: int, shadow_size: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = border
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_right = radius
	style.corner_radius_bottom_left = radius
	style.shadow_color = Color(0, 0, 0, 0.30)
	style.shadow_size = shadow_size
	return style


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


func _refresh_stage_button_labels() -> void:
	stage_day01_button.text = _build_stage_button_text("encounter_day_01", Loc.tr_text("ui.day_01"))
	stage_night01_button.text = _build_stage_button_text("encounter_night_01", Loc.tr_text("ui.night_01"))
	stage_day02_button.text = _build_stage_button_text("encounter_day_02", Loc.tr_text("ui.day_02"))
	stage_night02_button.text = _build_stage_button_text("encounter_night_02", Loc.tr_text("ui.night_02"))
	tutorial_map_button.text = "%s\n%s" % [Loc.tr_text("ui.menu_tutorial_demo"), _menu_text("系统引导", "Guided run")]


func _build_stage_button_text(encounter_id: String, title_text: String) -> String:
	var tag_text: String = _menu_text("已锁定", "Locked")
	if ProfileService.is_encounter_unlocked(encounter_id):
		tag_text = _menu_text("当前路径", "Current route") if encounter_id == last_selected_encounter_id else _menu_text("已开放", "Unlocked")
	return "%s\n%s" % [title_text, tag_text]
