extends Node


const LOG_DIR := "user://logs"
const LOG_FILE := "user://logs/runtime.log"
const PROJECT_LOG_DIR := "res://runtime_logs"
const PROJECT_LOG_FILE := "res://runtime_logs/runtime.log"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LOG_DIR))
	clear_log()
	write_log("logger", "session started")


func clear_log() -> void:
	var file: FileAccess = FileAccess.open(LOG_FILE, FileAccess.WRITE)
	if file != null:
		file.store_line("=== Status Chain Tactics Runtime Log ===")
	_ensure_project_log_dir()
	var project_file: FileAccess = FileAccess.open(PROJECT_LOG_FILE, FileAccess.WRITE)
	if project_file != null:
		project_file.store_line("=== Status Chain Tactics Runtime Log ===")


func write_log(category: String, message: String, data: Dictionary = {}) -> void:
	var timestamp: String = Time.get_datetime_string_from_system()
	var line: String = "[%s][%s] %s" % [timestamp, category, message]
	if not data.is_empty():
		line += " | %s" % JSON.stringify(data)
	print(line)
	_append_line(line)


func get_log_path() -> String:
	return ProjectSettings.globalize_path(LOG_FILE)


func get_project_log_path() -> String:
	return ProjectSettings.globalize_path(PROJECT_LOG_FILE)


func _append_line(text: String) -> void:
	var file: FileAccess = FileAccess.open(LOG_FILE, FileAccess.READ_WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_line(text)
	_ensure_project_log_dir()
	var project_file: FileAccess = FileAccess.open(PROJECT_LOG_FILE, FileAccess.READ_WRITE)
	if project_file != null:
		project_file.seek_end()
		project_file.store_line(text)


func _ensure_project_log_dir() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PROJECT_LOG_DIR))
