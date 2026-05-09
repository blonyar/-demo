extends Node


const PROFILE_PATH: String = "user://profile_v1.json"
const DEFAULT_CAMPAIGN_ID: String = "campaign_ch1"

var _profile: Dictionary = {}
var _campaign_service: CampaignService = CampaignService.new()
var _campaign_data: Dictionary = {}


func _ready() -> void:
	_campaign_data = _campaign_service.load_campaign(DEFAULT_CAMPAIGN_ID)
	load_profile()


func load_profile() -> Dictionary:
	var default_profile: Dictionary = _build_default_profile()
	if not FileAccess.file_exists(PROFILE_PATH):
		_profile = default_profile
		save_profile()
		return get_profile()

	var file: FileAccess = FileAccess.open(PROFILE_PATH, FileAccess.READ)
	if file == null:
		push_error("Failed to open profile: %s" % PROFILE_PATH)
		_profile = default_profile
		save_profile()
		return get_profile()

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid profile json: %s" % PROFILE_PATH)
		_profile = default_profile
		save_profile()
		return get_profile()

	_profile = _normalize_profile(parsed)
	save_profile()
	return get_profile()


func save_profile() -> void:
	var file: FileAccess = FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Failed to save profile: %s" % PROFILE_PATH)
		return
	file.store_string(JSON.stringify(_profile, "\t"))


func get_profile() -> Dictionary:
	return _profile.duplicate(true)


func get_last_played_encounter_id() -> String:
	return str(_profile.get("last_played_encounter_id", ""))


func get_last_played_node_id(campaign_id: String = DEFAULT_CAMPAIGN_ID) -> String:
	if campaign_id != DEFAULT_CAMPAIGN_ID:
		return ""
	var campaign_state: Dictionary = _get_campaign_state()
	return str(campaign_state.get("last_node_id", "")).strip_edges()


func set_last_played_encounter_id(encounter_id: String) -> void:
	var sanitized_encounter_id: String = encounter_id.strip_edges()
	if sanitized_encounter_id.is_empty():
		return
	var campaign_node_id: String = _campaign_service.get_node_id_for_encounter(_campaign_data, sanitized_encounter_id)
	if not campaign_node_id.is_empty():
		var campaign_state: Dictionary = _get_campaign_state()
		if str(campaign_state.get("last_node_id", "")).strip_edges() == campaign_node_id and get_last_played_encounter_id() == sanitized_encounter_id:
			return
		campaign_state["last_node_id"] = campaign_node_id
		_profile["campaign"] = campaign_state
		_profile["last_played_encounter_id"] = sanitized_encounter_id
		save_profile()
		return
	if get_last_played_encounter_id() == sanitized_encounter_id:
		return
	_profile["last_played_encounter_id"] = sanitized_encounter_id
	save_profile()


func is_encounter_unlocked(encounter_id: String) -> bool:
	return _has_string_entry(_profile.get("unlocked_encounter_ids", []), encounter_id)


func unlock_encounter(encounter_id: String) -> void:
	var node_id: String = _campaign_service.get_node_id_for_encounter(_campaign_data, encounter_id)
	if not node_id.is_empty():
		unlock_campaign_node(node_id)
		return
	_append_unique_profile_entry("unlocked_encounter_ids", encounter_id)


func mark_encounter_completed(encounter_id: String) -> void:
	var node_id: String = _campaign_service.get_node_id_for_encounter(_campaign_data, encounter_id)
	if not node_id.is_empty():
		mark_campaign_node_completed(node_id)
		return
	_append_unique_profile_entry("completed_encounter_ids", encounter_id)


func is_campaign_node_unlocked(node_id: String) -> bool:
	return _has_string_entry(_get_campaign_state().get("unlocked_node_ids", []), node_id)


func unlock_campaign_node(node_id: String) -> void:
	_update_campaign_state_entries("unlocked_node_ids", node_id)


func mark_campaign_node_completed(node_id: String) -> void:
	_update_campaign_state_entries("completed_node_ids", node_id)


func advance_campaign_on_victory(encounter_id: String, campaign_id: String = DEFAULT_CAMPAIGN_ID) -> String:
	if campaign_id != DEFAULT_CAMPAIGN_ID:
		return ""
	var sanitized_encounter_id: String = encounter_id.strip_edges()
	if sanitized_encounter_id.is_empty():
		return ""
	var node_id: String = _campaign_service.get_node_id_for_encounter(_campaign_data, sanitized_encounter_id)
	var next_encounter_id: String = _campaign_service.get_next_encounter_id_for_encounter(_campaign_data, sanitized_encounter_id)
	if node_id.is_empty():
		mark_encounter_completed(sanitized_encounter_id)
		if not next_encounter_id.is_empty():
			unlock_encounter(next_encounter_id)
		return next_encounter_id
	var campaign_state: Dictionary = _get_campaign_state()
	var completed_node_ids: Array[String] = _normalize_string_array(campaign_state.get("completed_node_ids", []))
	if not completed_node_ids.has(node_id):
		completed_node_ids.append(node_id)
	var unlocked_node_ids: Array[String] = _normalize_string_array(campaign_state.get("unlocked_node_ids", []))
	for next_node_id in _campaign_service.get_next_node_ids(_campaign_data, node_id):
		if next_node_id.is_empty() or unlocked_node_ids.has(next_node_id):
			continue
		unlocked_node_ids.append(next_node_id)
	var next_node_id: String = _campaign_service.get_node_id_for_encounter(_campaign_data, next_encounter_id)
	if not next_node_id.is_empty():
		campaign_state["last_node_id"] = next_node_id
	elif str(campaign_state.get("last_node_id", "")).strip_edges() == node_id:
		campaign_state["last_node_id"] = node_id
	campaign_state["completed_node_ids"] = completed_node_ids
	campaign_state["unlocked_node_ids"] = unlocked_node_ids
	_profile["campaign"] = campaign_state
	_sync_legacy_progress_fields(_profile, _profile)
	save_profile()
	return next_encounter_id


func mark_tutorial_completed(tutorial_id: String) -> void:
	_append_unique_profile_entry("completed_tutorial_ids", tutorial_id)


func is_tutorial_completed(tutorial_id: String) -> bool:
	return _has_string_entry(_profile.get("completed_tutorial_ids", []), tutorial_id)


func get_locale() -> String:
	var settings: Dictionary = _normalize_settings(_profile.get("settings", {}))
	return str(settings.get("locale", "")).strip_edges()


func set_locale(locale: String) -> void:
	var sanitized_locale: String = locale.strip_edges().to_lower()
	if sanitized_locale.is_empty():
		return
	var settings: Dictionary = _normalize_settings(_profile.get("settings", {}))
	if str(settings.get("locale", "")) == sanitized_locale:
		return
	settings["locale"] = sanitized_locale
	_profile["settings"] = settings
	save_profile()


func get_audio_settings() -> Dictionary:
	var settings: Dictionary = _normalize_settings(_profile.get("settings", {}))
	return settings.get("audio", {}).duplicate(true)


func set_audio_setting(bus_name: String, value: float) -> void:
	var sanitized_bus_name: String = bus_name.strip_edges().to_lower()
	if sanitized_bus_name.is_empty():
		return
	var settings: Dictionary = _normalize_settings(_profile.get("settings", {}))
	var audio_settings: Dictionary = settings.get("audio", {}).duplicate(true)
	audio_settings[sanitized_bus_name] = clampf(value, 0.0, 1.0)
	settings["audio"] = audio_settings
	_profile["settings"] = settings
	save_profile()


func _append_unique_profile_entry(key: String, value: String) -> void:
	var sanitized_value: String = value.strip_edges()
	if sanitized_value.is_empty():
		return
	var items: Array[String] = _normalize_string_array(_profile.get(key, []))
	if items.has(sanitized_value):
		return
	items.append(sanitized_value)
	_profile[key] = items
	save_profile()


func _build_default_profile() -> Dictionary:
	var default_unlocked_node_ids: Array[String] = _campaign_service.get_default_unlocked_node_ids(_campaign_data)
	var default_unlocked_encounter_ids: Array[String] = _campaign_service.get_default_unlocked_encounter_ids(_campaign_data)
	if default_unlocked_encounter_ids.is_empty():
		default_unlocked_encounter_ids = ["encounter_day_01"]
	return {
		"version": 2,
		"last_played_encounter_id": "",
		"unlocked_encounter_ids": default_unlocked_encounter_ids,
		"completed_encounter_ids": [],
		"completed_tutorial_ids": [],
		"campaign": {
			"current_campaign_id": DEFAULT_CAMPAIGN_ID,
			"last_node_id": "",
			"unlocked_node_ids": default_unlocked_node_ids,
			"completed_node_ids": []
		},
		"settings": {
			"locale": "",
			"audio": {
				"master": 1.0,
				"music": 1.0,
				"sfx": 1.0
			}
		}
	}


func _normalize_profile(raw_profile: Dictionary) -> Dictionary:
	var profile: Dictionary = _build_default_profile()
	var completed_tutorial_ids: Array[String] = _normalize_string_array(raw_profile.get("completed_tutorial_ids", []))
	var settings: Dictionary = _normalize_settings(raw_profile.get("settings", {}))
	profile["version"] = max(2, int(raw_profile.get("version", 1)))
	profile["campaign"] = _normalize_campaign_state(raw_profile.get("campaign", {}), raw_profile)
	profile["completed_tutorial_ids"] = completed_tutorial_ids
	profile["settings"] = settings
	_sync_legacy_progress_fields(profile, raw_profile)
	return profile


func _normalize_campaign_state(raw_campaign_state: Variant, raw_profile: Dictionary) -> Dictionary:
	var default_campaign_state: Dictionary = _build_default_profile().get("campaign", {}).duplicate(true)
	var campaign_state: Dictionary = default_campaign_state.duplicate(true)
	var legacy_last_encounter_id: String = str(raw_profile.get("last_played_encounter_id", "")).strip_edges()
	var legacy_unlocked_nodes: Array[String] = _map_encounter_ids_to_node_ids(raw_profile.get("unlocked_encounter_ids", []))
	var legacy_completed_nodes: Array[String] = _map_encounter_ids_to_node_ids(raw_profile.get("completed_encounter_ids", []))
	if typeof(raw_campaign_state) == TYPE_DICTIONARY:
		campaign_state["current_campaign_id"] = str(raw_campaign_state.get("current_campaign_id", DEFAULT_CAMPAIGN_ID)).strip_edges()
		campaign_state["last_node_id"] = str(raw_campaign_state.get("last_node_id", "")).strip_edges()
		campaign_state["unlocked_node_ids"] = _normalize_string_array(raw_campaign_state.get("unlocked_node_ids", legacy_unlocked_nodes))
		campaign_state["completed_node_ids"] = _normalize_string_array(raw_campaign_state.get("completed_node_ids", legacy_completed_nodes))
	else:
		campaign_state["unlocked_node_ids"] = legacy_unlocked_nodes
		campaign_state["completed_node_ids"] = legacy_completed_nodes
	if _normalize_string_array(campaign_state.get("unlocked_node_ids", [])).is_empty() and not legacy_unlocked_nodes.is_empty():
		campaign_state["unlocked_node_ids"] = legacy_unlocked_nodes
	if _normalize_string_array(campaign_state.get("completed_node_ids", [])).is_empty() and not legacy_completed_nodes.is_empty():
		campaign_state["completed_node_ids"] = legacy_completed_nodes
	if str(campaign_state.get("last_node_id", "")).strip_edges().is_empty() and not legacy_last_encounter_id.is_empty():
		campaign_state["last_node_id"] = _campaign_service.get_node_id_for_encounter(_campaign_data, legacy_last_encounter_id)
	if _normalize_string_array(campaign_state.get("unlocked_node_ids", [])).is_empty():
		campaign_state["unlocked_node_ids"] = _campaign_service.get_default_unlocked_node_ids(_campaign_data)
	return campaign_state


func _get_campaign_state() -> Dictionary:
	if typeof(_profile.get("campaign", {})) != TYPE_DICTIONARY:
		return _build_default_profile().get("campaign", {}).duplicate(true)
	return (_profile.get("campaign", {}) as Dictionary).duplicate(true)


func _update_campaign_state_entries(key: String, value: String) -> void:
	var sanitized_value: String = value.strip_edges()
	if sanitized_value.is_empty():
		return
	var campaign_state: Dictionary = _get_campaign_state()
	var items: Array[String] = _normalize_string_array(campaign_state.get(key, []))
	if items.has(sanitized_value):
		return
	items.append(sanitized_value)
	campaign_state[key] = items
	_profile["campaign"] = campaign_state
	_sync_legacy_progress_fields(_profile, _profile)
	save_profile()


func _sync_legacy_progress_fields(profile: Dictionary, raw_profile: Dictionary) -> void:
	var campaign_state: Dictionary = profile.get("campaign", {}).duplicate(true)
	var last_node_id: String = str(campaign_state.get("last_node_id", "")).strip_edges()
	var last_played_encounter_id: String = _campaign_service.get_encounter_id_for_node(_campaign_data, last_node_id)
	if last_played_encounter_id.is_empty():
		var legacy_last_encounter_id: String = str(raw_profile.get("last_played_encounter_id", "")).strip_edges()
		if _campaign_service.get_node_id_for_encounter(_campaign_data, legacy_last_encounter_id).is_empty():
			last_played_encounter_id = legacy_last_encounter_id
	profile["last_played_encounter_id"] = last_played_encounter_id
	var unlocked_encounter_ids: Array[String] = _map_node_ids_to_encounter_ids(campaign_state.get("unlocked_node_ids", []), raw_profile.get("unlocked_encounter_ids", []))
	if unlocked_encounter_ids.is_empty():
		unlocked_encounter_ids = _campaign_service.get_default_unlocked_encounter_ids(_campaign_data)
	profile["unlocked_encounter_ids"] = unlocked_encounter_ids
	profile["completed_encounter_ids"] = _map_node_ids_to_encounter_ids(campaign_state.get("completed_node_ids", []), raw_profile.get("completed_encounter_ids", []))


func _map_encounter_ids_to_node_ids(encounter_ids: Variant) -> Array[String]:
	var result: Array[String] = []
	for encounter_id in _normalize_string_array(encounter_ids):
		var node_id: String = _campaign_service.get_node_id_for_encounter(_campaign_data, encounter_id)
		if node_id.is_empty() or result.has(node_id):
			continue
		result.append(node_id)
	return result


func _map_node_ids_to_encounter_ids(node_ids: Variant, legacy_encounter_ids: Variant = []) -> Array[String]:
	var result: Array[String] = []
	for node_id in _normalize_string_array(node_ids):
		var encounter_id: String = _campaign_service.get_encounter_id_for_node(_campaign_data, node_id)
		if encounter_id.is_empty() or result.has(encounter_id):
			continue
		result.append(encounter_id)
	for legacy_encounter_id in _normalize_string_array(legacy_encounter_ids):
		if result.has(legacy_encounter_id):
			continue
		if not _campaign_service.get_node_id_for_encounter(_campaign_data, legacy_encounter_id).is_empty():
			continue
		result.append(legacy_encounter_id)
	return result


func _normalize_settings(raw_settings: Variant) -> Dictionary:
	var default_settings: Dictionary = _build_default_profile().get("settings", {}).duplicate(true)
	if typeof(raw_settings) != TYPE_DICTIONARY:
		return default_settings
	var settings: Dictionary = default_settings.duplicate(true)
	var locale: String = str(raw_settings.get("locale", settings.get("locale", ""))).strip_edges().to_lower()
	settings["locale"] = locale
	var default_audio: Dictionary = settings.get("audio", {}).duplicate(true)
	var raw_audio: Variant = raw_settings.get("audio", {})
	if typeof(raw_audio) == TYPE_DICTIONARY:
		for bus_name in default_audio.keys():
			default_audio[bus_name] = clampf(float(raw_audio.get(bus_name, default_audio[bus_name])), 0.0, 1.0)
	settings["audio"] = default_audio
	return settings


func _normalize_string_array(values: Variant) -> Array[String]:
	var result: Array[String] = []
	if typeof(values) != TYPE_ARRAY:
		return result
	for value in values:
		var text: String = str(value).strip_edges()
		if text.is_empty() or result.has(text):
			continue
		result.append(text)
	return result


func _has_string_entry(values: Variant, target: String) -> bool:
	var sanitized_target: String = target.strip_edges()
	if sanitized_target.is_empty():
		return false
	for value in _normalize_string_array(values):
		if value == sanitized_target:
			return true
	return false
