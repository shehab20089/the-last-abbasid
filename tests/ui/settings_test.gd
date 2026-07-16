extends Node
## Automated test for GameSettings + the settings menu (GDD §17.3, §25.3):
## audio buses exist and respond, values persist to user://settings.cfg and
## reload, settings stay separate from the gameplay save, menu widgets sync
## and drive settings both ways, and the camera consumes invert-Y and stick
## sensitivity live. Fullscreen/VSync are storage-only here — headless
## display servers ignore window modes (manual smoke covers them).

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"
const SETTINGS_MENU_SCENE_PATH: String = "res://scenes/ui/settings_menu.tscn"

var _failures: int = 0
var _menu_closed_seen: bool = false

func _ready() -> void:
	Engine.max_fps = 60
	_run.call_deferred()

func _run() -> void:
	await _test_sequence()
	GameSettings.reset_to_defaults()
	print("Settings test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence() -> void:
	GameSettings.reset_to_defaults()
	_check(GameSettings.master_volume == 1.0 and not GameSettings.invert_y, "defaults in place")
	_check(AudioServer.get_bus_index("Effects") >= 0 and AudioServer.get_bus_index("Dialogue") >= 0 \
			and AudioServer.get_bus_index("Ambience") >= 0, "audio buses exist")

	# --- Applying and persisting.
	GameSettings.set_master_volume(0.5)
	_check(absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.01,
			"master volume applies to the Master bus")
	GameSettings.set_mouse_sensitivity_scale(1.8)
	GameSettings.set_invert_y(true)
	GameSettings.set_vsync(false)
	# Trash the in-memory values, then reload from disk.
	GameSettings.master_volume = 0.123
	GameSettings.mouse_sensitivity_scale = 0.5
	GameSettings.invert_y = false
	GameSettings.vsync = true
	GameSettings.load_settings()
	_check(is_equal_approx(GameSettings.master_volume, 0.5) \
			and is_equal_approx(GameSettings.mouse_sensitivity_scale, 1.8) \
			and GameSettings.invert_y and not GameSettings.vsync,
			"settings persist to disk and reload")
	SaveManager.delete_save()
	_check(FileAccess.file_exists(GameSettings.SETTINGS_PATH),
			"settings file separate from the gameplay save")

	# --- Menu widget wiring.
	var menu: Control = (load(SETTINGS_MENU_SCENE_PATH) as PackedScene).instantiate() as Control
	add_child(menu)
	await _wait(0.1)
	var mouse_slider: HSlider = menu.get_node("%MouseSensSlider") as HSlider
	_check(is_equal_approx(mouse_slider.value, 1.8), "menu syncs values from settings")
	var master_slider: HSlider = menu.get_node("%MasterSlider") as HSlider
	master_slider.value = 0.4
	_check(is_equal_approx(GameSettings.master_volume, 0.4), "slider drives settings")
	var invert_check: CheckButton = menu.get_node("%InvertYCheck") as CheckButton
	invert_check.button_pressed = false
	_check(not GameSettings.invert_y, "toggle drives settings")
	menu.closed.connect(func() -> void: _menu_closed_seen = true)
	menu.open()
	(menu.get_node("%BackButton") as Button).pressed.emit()
	_check(not menu.visible and _menu_closed_seen, "back closes the menu")
	menu.queue_free()
	await _wait(0.2)

	# --- Live camera consumption (arena).
	var arena: Node = (load(ARENA_SCENE_PATH) as PackedScene).instantiate()
	add_child(arena)
	await _wait(0.8)
	var rig: CameraRig = arena.get_node("CameraRig") as CameraRig
	var pitch_pivot: Node3D = rig.get_node("PitchPivot") as Node3D

	GameSettings.set_invert_y(false)
	GameSettings.set_stick_sensitivity_scale(1.0)
	var pitch_delta_normal: float = await _measure_pitch_delta(pitch_pivot, 0.25)
	_check(pitch_delta_normal > 0.01, "stick up looks up when not inverted")
	GameSettings.set_invert_y(true)
	var pitch_delta_inverted: float = await _measure_pitch_delta(pitch_pivot, 0.25)
	_check(pitch_delta_inverted < -0.01, "invert Y flips stick pitch")
	GameSettings.set_invert_y(false)

	var yaw_normal: float = await _measure_yaw_delta(rig, 0.3)
	GameSettings.set_stick_sensitivity_scale(2.0)
	var yaw_scaled: float = await _measure_yaw_delta(rig, 0.3)
	var ratio: float = absf(yaw_scaled) / maxf(absf(yaw_normal), 0.0001)
	_check(ratio > 1.5 and ratio < 2.5, "controller sensitivity scales yaw rate (x%.2f)" % ratio)

func _measure_pitch_delta(pitch_pivot: Node3D, seconds: float) -> float:
	var before: float = pitch_pivot.rotation.x
	Input.action_press(&"camera_up")
	await _wait(seconds)
	Input.action_release(&"camera_up")
	await _wait(0.1)
	return pitch_pivot.rotation.x - before

func _measure_yaw_delta(rig: Node3D, seconds: float) -> float:
	var before: float = rig.rotation.y
	Input.action_press(&"camera_right")
	await _wait(seconds)
	Input.action_release(&"camera_right")
	await _wait(0.1)
	return rig.rotation.y - before

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
