extends Node
## Autoload `SaveManager` (GDD §22.3, §22.12, §25.3): versioned, validated,
## atomic-where-practical save file IO. Pure serialization — GameSession owns
## the state and the schema content.

const SAVE_PATH: String = "user://savegame.json"
const SAVE_TMP_PATH: String = "user://savegame.json.tmp"
const SAVE_VERSION: int = 1
const REQUIRED_KEYS: Array[String] = ["chapter_id", "checkpoint_id", "world_flags", "play_time_seconds"]

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

## Writes to a temp file first, then swaps it into place.
func save_game(data: Dictionary) -> bool:
	var stamped: Dictionary = data.duplicate(true)
	stamped["save_version"] = SAVE_VERSION
	var file: FileAccess = FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: cannot open temp save for writing (%s)." % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(stamped, "\t"))
	file.close()
	var dir: DirAccess = DirAccess.open("user://")
	if dir == null:
		push_error("SaveManager: cannot open user:// directory.")
		return false
	if dir.file_exists(SAVE_PATH.get_file()):
		dir.remove(SAVE_PATH.get_file())
	var rename_error: Error = dir.rename(SAVE_TMP_PATH.get_file(), SAVE_PATH.get_file())
	if rename_error != OK:
		push_error("SaveManager: failed to move save into place (error %d)." % rename_error)
		return false
	return true

## Returns the validated save dictionary, or {} when absent/corrupt/old.
## Corrupted saves must fail safely (§25.3) — never crash, never half-load.
func load_game() -> Dictionary:
	if not has_save():
		return {}
	var text: String = FileAccess.get_file_as_string(SAVE_PATH)
	if text.is_empty():
		push_warning("SaveManager: save file unreadable or empty; ignoring it.")
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null or not (parsed is Dictionary):
		push_warning("SaveManager: corrupted save rejected.")
		return {}
	var data: Dictionary = parsed
	if not _validate(data):
		return {}
	return data

func delete_save() -> void:
	var dir: DirAccess = DirAccess.open("user://")
	if dir == null:
		return
	if dir.file_exists(SAVE_PATH.get_file()):
		dir.remove(SAVE_PATH.get_file())
	if dir.file_exists(SAVE_TMP_PATH.get_file()):
		dir.remove(SAVE_TMP_PATH.get_file())

func _validate(data: Dictionary) -> bool:
	var version: int = int(data.get("save_version", -1))
	if version != SAVE_VERSION:
		push_warning("SaveManager: unsupported save_version %d (expected %d); rejecting. Migration logic arrives when the version advances (GDD §0.1)." % [version, SAVE_VERSION])
		return false
	for key: String in REQUIRED_KEYS:
		if not data.has(key):
			push_warning("SaveManager: save missing required key '%s'; rejecting." % key)
			return false
	return true
