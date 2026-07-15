extends Node
## Automated test for SaveManager + GameSession save data (GDD §22.12 schema,
## §25.3 save matrix): round-trip, version stamping, corrupted save rejected
## safely, wrong version rejected, missing keys rejected, atomic temp
## cleanup, delete works. Three WARNING lines are expected — they are the
## rejection paths under test.

var _failures: int = 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	SaveManager.delete_save()
	_check(not SaveManager.has_save(), "starts with no save")

	GameSession.checkpoint_id = &"cp_test"
	GameSession.set_world_flag(&"archive_shortcut_open", true)
	GameSession.play_time_seconds = 12.5
	_check(GameSession.save_now(), "save_now succeeds")
	_check(SaveManager.has_save(), "save file exists")
	_check(not FileAccess.file_exists(SaveManager.SAVE_TMP_PATH), "temp file cleaned up")

	var data: Dictionary = SaveManager.load_game()
	_check(not data.is_empty(), "load returns data")
	_check(int(data.get("save_version", -1)) == SaveManager.SAVE_VERSION, "save is version-stamped")
	_check(str(data.get("checkpoint_id", "")) == "cp_test", "checkpoint id round-trips")
	var flags: Variant = data.get("world_flags", {})
	_check(flags is Dictionary and bool((flags as Dictionary).get("archive_shortcut_open", false)),
			"world flag round-trips")
	_check(is_equal_approx(float(data.get("play_time_seconds", 0.0)), 12.5), "play time round-trips")

	GameSession.checkpoint_id = &""
	GameSession.world_flags = {}
	GameSession.apply_save_data(data)
	_check(GameSession.checkpoint_id == &"cp_test", "apply_save_data restores the checkpoint id")
	_check(GameSession.get_world_flag(&"archive_shortcut_open"), "apply_save_data restores flags")

	_write_raw("{ this is not json")
	_check(SaveManager.load_game().is_empty(), "corrupted save rejected safely (expected WARNING)")

	_write_raw(JSON.stringify({
		"save_version": 99, "chapter_id": "x", "checkpoint_id": "y",
		"world_flags": {}, "play_time_seconds": 0,
	}))
	_check(SaveManager.load_game().is_empty(), "wrong save_version rejected (expected WARNING)")

	_write_raw(JSON.stringify({"save_version": SaveManager.SAVE_VERSION}))
	_check(SaveManager.load_game().is_empty(), "missing keys rejected (expected WARNING)")

	SaveManager.delete_save()
	_check(not SaveManager.has_save(), "delete_save removes the file")

	print("Save manager test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _write_raw(text: String) -> void:
	var file: FileAccess = FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
