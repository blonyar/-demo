extends RefCounted
class_name CampaignService


const DEFAULT_CAMPAIGN_ID: String = "campaign_ch1"

var _config_loader: ConfigLoader = ConfigLoader.new()
var _campaign_cache: Dictionary = {}


func load_campaign(campaign_id: String = DEFAULT_CAMPAIGN_ID) -> Dictionary:
	var resolved_campaign_id: String = _resolve_campaign_id(campaign_id)
	if not _campaign_cache.has(resolved_campaign_id):
		var raw_campaign: Dictionary = _config_loader.load_campaign(resolved_campaign_id)
		_campaign_cache[resolved_campaign_id] = _normalize_campaign(resolved_campaign_id, raw_campaign)
	return _campaign_cache.get(resolved_campaign_id, {}).duplicate(true)


func get_start_node_id(campaign_data: Dictionary) -> String:
	return str(campaign_data.get("start_node_id", "")).strip_edges()


func get_start_encounter_id(campaign_data: Dictionary) -> String:
	return get_encounter_id_for_node(campaign_data, get_start_node_id(campaign_data))


func get_node_by_id(campaign_data: Dictionary, node_id: String) -> Dictionary:
	var sanitized_node_id: String = node_id.strip_edges()
	if sanitized_node_id.is_empty():
		return {}
	for node_variant in campaign_data.get("nodes", []):
		if typeof(node_variant) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = node_variant
		if str(node.get("id", "")).strip_edges() == sanitized_node_id:
			return node.duplicate(true)
	return {}


func get_node_by_encounter_id(campaign_data: Dictionary, encounter_id: String) -> Dictionary:
	var sanitized_encounter_id: String = encounter_id.strip_edges()
	if sanitized_encounter_id.is_empty():
		return {}
	for node_variant in campaign_data.get("nodes", []):
		if typeof(node_variant) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = node_variant
		if str(node.get("encounter_id", "")).strip_edges() == sanitized_encounter_id:
			return node.duplicate(true)
	return {}


func get_node_id_for_encounter(campaign_data: Dictionary, encounter_id: String) -> String:
	return str(get_node_by_encounter_id(campaign_data, encounter_id).get("id", "")).strip_edges()


func get_encounter_id_for_node(campaign_data: Dictionary, node_id: String) -> String:
	return str(get_node_by_id(campaign_data, node_id).get("encounter_id", "")).strip_edges()


func get_next_node_ids(campaign_data: Dictionary, node_id: String) -> Array[String]:
	var node: Dictionary = get_node_by_id(campaign_data, node_id)
	return _normalize_string_array(node.get("next_node_ids", []))


func get_next_encounter_id_for_encounter(campaign_data: Dictionary, encounter_id: String) -> String:
	var node: Dictionary = get_node_by_encounter_id(campaign_data, encounter_id)
	if node.is_empty():
		return ""
	for next_node_id in _normalize_string_array(node.get("next_node_ids", [])):
		var next_encounter_id: String = get_encounter_id_for_node(campaign_data, next_node_id)
		if not next_encounter_id.is_empty():
			return next_encounter_id
	return ""


func get_default_unlocked_node_ids(campaign_data: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for node_variant in campaign_data.get("nodes", []):
		if typeof(node_variant) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = node_variant
		if not bool(node.get("unlocked_by_default", false)):
			continue
		var node_id: String = str(node.get("id", "")).strip_edges()
		if not node_id.is_empty() and not result.has(node_id):
			result.append(node_id)
	if result.is_empty():
		var start_node_id: String = get_start_node_id(campaign_data)
		if not start_node_id.is_empty():
			result.append(start_node_id)
	return result


func get_default_unlocked_encounter_ids(campaign_data: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for node_id in get_default_unlocked_node_ids(campaign_data):
		var encounter_id: String = get_encounter_id_for_node(campaign_data, node_id)
		if not encounter_id.is_empty() and not result.has(encounter_id):
			result.append(encounter_id)
	return result


func get_ordered_encounter_ids(campaign_data: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var seen_node_ids: Array[String] = []
	for chapter_variant in campaign_data.get("chapters", []):
		if typeof(chapter_variant) != TYPE_DICTIONARY:
			continue
		var chapter: Dictionary = chapter_variant
		for node_id in _normalize_string_array(chapter.get("node_ids", [])):
			if seen_node_ids.has(node_id):
				continue
			seen_node_ids.append(node_id)
			var encounter_id: String = get_encounter_id_for_node(campaign_data, node_id)
			if not encounter_id.is_empty() and not result.has(encounter_id):
				result.append(encounter_id)
	for node_variant in campaign_data.get("nodes", []):
		if typeof(node_variant) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = node_variant
		var encounter_id: String = str(node.get("encounter_id", "")).strip_edges()
		if not encounter_id.is_empty() and not result.has(encounter_id):
			result.append(encounter_id)
	return result


func _resolve_campaign_id(campaign_id: String) -> String:
	var resolved_campaign_id: String = campaign_id.strip_edges()
	if resolved_campaign_id.is_empty():
		return DEFAULT_CAMPAIGN_ID
	return resolved_campaign_id


func _normalize_campaign(campaign_id: String, raw_campaign: Dictionary) -> Dictionary:
	var normalized_campaign: Dictionary = {
		"id": campaign_id,
		"name": str(raw_campaign.get("name", campaign_id)),
		"start_node_id": "",
		"chapters": [],
		"nodes": []
	}
	var nodes: Array = _normalize_nodes(raw_campaign)
	normalized_campaign["nodes"] = nodes
	var start_node_id: String = str(raw_campaign.get("start_node_id", "")).strip_edges()
	if not start_node_id.is_empty() and get_node_by_id({"nodes": nodes}, start_node_id).is_empty():
		var remapped_start_node_id: String = get_node_id_for_encounter({"nodes": nodes}, start_node_id)
		if not remapped_start_node_id.is_empty():
			start_node_id = remapped_start_node_id
	if start_node_id.is_empty():
		var legacy_start_encounter_id: String = str(raw_campaign.get("start_encounter_id", "")).strip_edges()
		if not legacy_start_encounter_id.is_empty():
			start_node_id = get_node_id_for_encounter({"nodes": nodes}, legacy_start_encounter_id)
	if start_node_id.is_empty() and not nodes.is_empty():
		start_node_id = str((nodes[0] as Dictionary).get("id", "")).strip_edges()
	normalized_campaign["start_node_id"] = start_node_id
	normalized_campaign["chapters"] = _normalize_chapters(raw_campaign, nodes, campaign_id)
	return normalized_campaign


func _normalize_nodes(raw_campaign: Dictionary) -> Array:
	var normalized_nodes: Array = []
	var raw_nodes: Array = raw_campaign.get("nodes", [])
	if raw_nodes.is_empty():
		raw_nodes = raw_campaign.get("encounters", [])
	var seen_node_ids: Array[String] = []
	for index in raw_nodes.size():
		var node_variant: Variant = raw_nodes[index]
		if typeof(node_variant) != TYPE_DICTIONARY:
			continue
		var raw_node: Dictionary = node_variant
		var encounter_id: String = str(raw_node.get("encounter_id", raw_node.get("id", ""))).strip_edges()
		if encounter_id.is_empty():
			continue
		var node_id: String = str(raw_node.get("id", "")).strip_edges()
		if node_id.is_empty() or node_id == encounter_id:
			node_id = _default_node_id_for_encounter(encounter_id)
		if seen_node_ids.has(node_id):
			continue
		seen_node_ids.append(node_id)
		var next_node_ids: Array[String] = _normalize_string_array(raw_node.get("next_node_ids", []))
		for next_node_index in range(next_node_ids.size()):
			var next_node_id: String = next_node_ids[next_node_index]
			if get_node_by_id({"nodes": normalized_nodes}, next_node_id).is_empty() and next_node_id.begins_with("encounter_"):
				next_node_ids[next_node_index] = _default_node_id_for_encounter(next_node_id)
		if next_node_ids.is_empty():
			var next_encounter_id: String = str(raw_node.get("next_encounter_id", "")).strip_edges()
			if not next_encounter_id.is_empty():
				next_node_ids.append(_default_node_id_for_encounter(next_encounter_id))
		normalized_nodes.append({
			"id": node_id,
			"encounter_id": encounter_id,
			"chapter_id": str(raw_node.get("chapter_id", "chapter_01")).strip_edges(),
			"next_node_ids": next_node_ids,
			"unlocked_by_default": bool(raw_node.get("unlocked_by_default", false)),
			"sort_order": int(raw_node.get("sort_order", index))
		})
	return normalized_nodes


func _normalize_chapters(raw_campaign: Dictionary, nodes: Array, campaign_id: String) -> Array:
	var normalized_chapters: Array = []
	var raw_chapters: Array = raw_campaign.get("chapters", [])
	if raw_chapters.is_empty():
		var default_node_ids: Array[String] = []
		for node_variant in nodes:
			if typeof(node_variant) != TYPE_DICTIONARY:
				continue
			var node: Dictionary = node_variant
			var node_id: String = str(node.get("id", "")).strip_edges()
			if not node_id.is_empty():
				default_node_ids.append(node_id)
		return [{
			"id": "%s_chapter_01" % campaign_id,
			"name": str(raw_campaign.get("name", "Chapter 1")),
			"node_ids": default_node_ids
		}]
	for chapter_index in raw_chapters.size():
		var chapter_variant: Variant = raw_chapters[chapter_index]
		if typeof(chapter_variant) != TYPE_DICTIONARY:
			continue
		var raw_chapter: Dictionary = chapter_variant
		var chapter_id: String = str(raw_chapter.get("id", "chapter_%02d" % [chapter_index + 1])).strip_edges()
		if chapter_id.is_empty():
			chapter_id = "chapter_%02d" % [chapter_index + 1]
		var node_ids: Array[String] = _normalize_string_array(raw_chapter.get("node_ids", []))
		normalized_chapters.append({
			"id": chapter_id,
			"name": str(raw_chapter.get("name", chapter_id)),
			"node_ids": node_ids
		})
	return normalized_chapters


func _default_node_id_for_encounter(encounter_id: String) -> String:
	var suffix: String = encounter_id.strip_edges().to_lower()
	if suffix.begins_with("encounter_"):
		suffix = suffix.trim_prefix("encounter_")
	return "node_%s" % suffix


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
