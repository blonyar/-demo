extends RefCounted
class_name ConfigLoader


var _cache: Dictionary = {
	"units": {},
	"skills": {},
	"statuses": {},
	"terrains": {},
	"maps": {},
	"encounters": {},
	"campaign": {},
	"tutorial": {}
}


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Missing file: %s" % path)
		return {}

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Failed to open file: %s" % path)
		return {}

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid json dictionary: %s" % path)
		return {}

	return parsed


func _load_cached(group: String, id: String) -> Dictionary:
	if _cache[group].has(id):
		return _cache[group][id]

	var path: String = "res://data/%s/%s.json" % [group, id]
	var data: Dictionary = _load_json(path)
	_cache[group][id] = data
	return data


func load_unit(id: String) -> Dictionary:
	return _load_cached("units", id)


func load_skill(id: String) -> Dictionary:
	return _load_cached("skills", id)


func load_status(id: String) -> Dictionary:
	return _load_cached("statuses", id)


func load_terrain(id: String) -> Dictionary:
	return _load_cached("terrains", id)


func load_map(id: String) -> Dictionary:
	return _load_cached("maps", id)


func load_encounter(id: String) -> Dictionary:
	return _load_cached("encounters", id)


func load_campaign(id: String) -> Dictionary:
	return _load_cached("campaign", id)


func load_tutorial(id: String) -> Dictionary:
	var tutorial_entry: Dictionary = _load_cached("tutorial", id).duplicate(true)
	if tutorial_entry.is_empty():
		return {}
	if str(tutorial_entry.get("id", "")).is_empty():
		tutorial_entry["id"] = id
	if str(tutorial_entry.get("category", "")).is_empty():
		tutorial_entry["category"] = "mechanic"
	if str(tutorial_entry.get("difficulty", "")).is_empty():
		tutorial_entry["difficulty"] = "beginner"
	if typeof(tutorial_entry.get("key_concepts", [])) != TYPE_ARRAY:
		tutorial_entry["key_concepts"] = []
	if typeof(tutorial_entry.get("prerequisites", [])) != TYPE_ARRAY:
		tutorial_entry["prerequisites"] = []
	if str(tutorial_entry.get("mode", "")).is_empty():
		tutorial_entry["mode"] = "demo"
	if str(tutorial_entry.get("completion_flag", "")).is_empty():
		tutorial_entry["completion_flag"] = id
	if str(tutorial_entry.get("guide_id", "")).is_empty():
		tutorial_entry["guide_id"] = ""
	if str(tutorial_entry.get("description", "")).is_empty():
		tutorial_entry["description"] = str(tutorial_entry.get("title", id))
	if str(tutorial_entry.get("duration_estimate", "")).is_empty():
		tutorial_entry["duration_estimate"] = Loc.tr_text("ui.tutorial_duration_short", "1-2m")
	return tutorial_entry


func load_tutorial_index() -> Dictionary:
	var tutorial_index: Dictionary = _load_json("res://data/tutorial/tutorial_index.json")
	if tutorial_index.is_empty():
		return {"items": []}
	if typeof(tutorial_index.get("items", [])) != TYPE_ARRAY:
		tutorial_index["items"] = []
	return tutorial_index
