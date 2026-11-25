extends Node

const SAVE_PATH := "user://profiles.json"
const DEBUG_NAME := "Debug"

var current := ""
var data := {}

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_load()
	if OS.is_debug_build():
		if not data.has(DEBUG_NAME):
			data[DEBUG_NAME] = {"completed": []}
	else:
		data.erase(DEBUG_NAME)
	if data.is_empty():
		data["Player 1"] = {"completed": []}
	if not data.has(current):
		current = names()[0]
	_save()

func names() -> Array:
	return data.keys()

func is_debug() -> bool:
	return current == DEBUG_NAME
	
func create(profile_name: String) -> bool:
	profile_name = profile_name.strip_edges()
	if profile_name == "" or data.has(profile_name) or profile_name.to_lower() == DEBUG_NAME.to_lower():
		return false
	data[profile_name] = {"completed": []}
	current = profile_name
	_save()
	return true

func select(profile_name: String) -> void:
	if data.has(profile_name):
		current = profile_name
		_save()

func delete(profile_name: String) -> void:
	if profile_name == DEBUG_NAME:
		return
	data.erase(profile_name)
	if data.is_empty():
		data["Player 1"] = {"completed": []}
	if not data.has(current):
		current = names()[0]
	_save()

func is_completed(level_id: String) -> bool:
	return level_id.to_lower() in data.get(current, {}).get("completed", [])

func complete_level(level_id: String) -> void:
	if is_debug() or level_id == "":
		return
	var list: Array = data[current]["completed"]
	var key := level_id.to_lower()
	if key not in list:
		list.append(key)
		_save()

func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"completed": current, "profiles": data}))

func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f:= FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		data = parsed.get("profiles", {})
		current = parsed.get("current", "")
