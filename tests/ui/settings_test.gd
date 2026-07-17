extends Node
## Automated test for GameSettings + the settings menu (GDD §17.3, §25.3):
## audio buses exist and respond, values persist to user://settings.cfg and
## reload, settings stay separate from the gameplay save, menu widgets sync
## and drive settings both ways, and the camera consumes invert-Y and stick
## sensitivity live. Fullscreen/VSync are storage-only here — headless
## display servers ignore window modes (manual smoke covers them).

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"
const SETTINGS_MENU_SCENE_PATH: String = "res://scenes/ui/settings_menu.tscn"
const PLAYER_HUD_SCENE_PATH: String = "res://scenes/ui/player_hud.tscn"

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
	GameSettings.set_subtitles_enabled(false)
	GameSettings.set_subtitle_scale(5.0)
	_check(is_equal_approx(GameSettings.subtitle_scale, GameSettings.SUBTITLE_SCALE_MAX),
			"subtitle scale clamps to its range")
	GameSettings.set_subtitle_scale(1.4)
	GameSettings.set_sprint_toggle(true)
	GameSettings.set_lock_on_hold(true)
	GameSettings.set_resolution(Vector2i(123, 456))
	_check(GameSettings.resolution == Vector2i.ZERO, "unsupported resolution is rejected")
	GameSettings.set_resolution(Vector2i(1920, 1080))
	# Trash the in-memory values, then reload from disk.
	GameSettings.master_volume = 0.123
	GameSettings.mouse_sensitivity_scale = 0.5
	GameSettings.invert_y = false
	GameSettings.vsync = true
	GameSettings.subtitles_enabled = true
	GameSettings.subtitle_scale = 1.0
	GameSettings.sprint_toggle = false
	GameSettings.lock_on_hold = false
	GameSettings.resolution = Vector2i.ZERO
	GameSettings.load_settings()
	_check(is_equal_approx(GameSettings.master_volume, 0.5) \
			and is_equal_approx(GameSettings.mouse_sensitivity_scale, 1.8) \
			and GameSettings.invert_y and not GameSettings.vsync \
			and not GameSettings.subtitles_enabled \
			and is_equal_approx(GameSettings.subtitle_scale, 1.4) \
			and GameSettings.sprint_toggle and GameSettings.lock_on_hold \
			and GameSettings.resolution == Vector2i(1920, 1080),
			"settings persist to disk and reload")
	GameSettings.set_subtitles_enabled(true)
	GameSettings.set_subtitle_scale(1.0)
	GameSettings.set_sprint_toggle(false)
	GameSettings.set_lock_on_hold(false)
	GameSettings.set_resolution(Vector2i.ZERO)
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
	var subtitles_check: CheckButton = menu.get_node("%SubtitlesCheck") as CheckButton
	subtitles_check.button_pressed = false
	_check(not GameSettings.subtitles_enabled, "subtitles toggle drives settings")
	var subtitle_size_slider: HSlider = menu.get_node("%SubtitleSizeSlider") as HSlider
	subtitle_size_slider.value = 1.5
	_check(is_equal_approx(GameSettings.subtitle_scale, 1.5), "subtitle size slider drives settings")
	GameSettings.set_subtitles_enabled(true)
	GameSettings.set_subtitle_scale(1.0)
	var sprint_toggle_check: CheckButton = menu.get_node("%SprintToggleCheck") as CheckButton
	sprint_toggle_check.button_pressed = true
	_check(GameSettings.sprint_toggle, "sprint-toggle check drives settings")
	var lock_hold_check: CheckButton = menu.get_node("%LockOnHoldCheck") as CheckButton
	lock_hold_check.button_pressed = true
	_check(GameSettings.lock_on_hold, "lock-on-hold check drives settings")
	GameSettings.set_sprint_toggle(false)
	GameSettings.set_lock_on_hold(false)
	var resolution_option: OptionButton = menu.get_node("%ResolutionOption") as OptionButton
	_check(resolution_option.item_count >= 2 \
			and resolution_option.get_item_metadata(0) == Vector2i.ZERO,
			"resolution picker lists Default plus real sizes")
	var picked_index: int = -1
	for index: int in resolution_option.item_count:
		if resolution_option.get_item_metadata(index) == Vector2i(1280, 720):
			picked_index = index
			break
	resolution_option.item_selected.emit(picked_index)
	_check(GameSettings.resolution == Vector2i(1280, 720), "resolution picker drives settings")
	GameSettings.set_resolution(Vector2i.ZERO)
	menu.open()
	_check(resolution_option.get_item_metadata(resolution_option.selected) == Vector2i.ZERO,
			"resolution picker syncs on open")
	_check(subtitles_check.button_pressed and is_equal_approx(subtitle_size_slider.value, 1.0),
			"menu syncs subtitle settings on open")
	(menu.get_node("%BackButton") as Button).pressed.emit()
	_check(not menu.visible and _menu_closed_seen, "back closes the menu")
	menu.queue_free()
	await _wait(0.2)

	# --- Subtitles honor the settings live in the HUD (§17.3, §18).
	var hud: CanvasLayer = (load(PLAYER_HUD_SCENE_PATH) as PackedScene).instantiate() as CanvasLayer
	add_child(hud)
	await _wait(0.1)
	var subtitle_label: Label = hud.get_node("%SubtitleLabel") as Label
	var base_size: int = subtitle_label.get_theme_font_size(&"font_size")
	hud.show_narrative_lines(PackedStringArray(["Tester: subtitles readable"]))
	await _wait(0.2)
	_check(subtitle_label.visible and subtitle_label.text == "Tester: subtitles readable",
			"subtitle line shows while enabled")
	GameSettings.set_subtitle_scale(1.5)
	_check(subtitle_label.get_theme_font_size(&"font_size") == roundi(base_size * 1.5),
			"subtitle size applies live while a line is up")
	GameSettings.set_subtitles_enabled(false)
	_check(not subtitle_label.visible, "disabling subtitles hides the line immediately")
	hud.show_narrative_lines(PackedStringArray(["Tester: this stays hidden"]))
	await _wait(0.2)
	_check(not subtitle_label.visible, "no subtitles while disabled")
	GameSettings.set_subtitles_enabled(true)
	GameSettings.set_subtitle_scale(1.0)
	_check(subtitle_label.get_theme_font_size(&"font_size") == base_size,
			"subtitle size restores with the setting")
	hud.queue_free()
	await _wait(0.2)

	# --- Live camera consumption (arena).
	var arena: Node = (load(ARENA_SCENE_PATH) as PackedScene).instantiate()
	add_child(arena)
	await _wait(0.8)
	var rig: CameraRig = arena.get_node("CameraRig") as CameraRig
	var pitch_pivot: Node3D = rig.get_node("PitchPivot") as Node3D

	# --- §18 input modes, live: sprint toggle + lock-on hold.
	var player: PlayerController = arena.get_node("Player") as PlayerController
	GameSettings.set_sprint_toggle(true)
	Input.action_press(&"move_forward")
	_tap(&"sprint")
	await _wait(0.8)
	_check(player.state_machine.get_current_state_name() == &"Sprint" \
			and not Input.is_action_pressed(&"sprint"),
			"sprint toggle: one tap sprints without holding")
	_tap(&"sprint")
	await _wait(0.4)
	_check(player.state_machine.get_current_state_name() == &"Move",
			"sprint toggle: second tap drops back to walking")
	Input.action_release(&"move_forward")
	GameSettings.set_sprint_toggle(false)
	await _wait(0.5)

	var dummy: Node3D = arena.find_child("DummyA", true, false) as Node3D
	GameSettings.set_lock_on_hold(true)
	player.global_position = dummy.global_position + Vector3(3.0, 0.1, 0.0)
	await _wait(0.3)
	_tap_press(&"lock_on")
	await _wait(0.2)
	_check(player.targeting.is_locked(), "lock-on hold: locks while the button is down")
	_tap_release(&"lock_on")
	await _wait(0.2)
	_check(not player.targeting.is_locked(), "lock-on hold: releases with the button")
	GameSettings.set_lock_on_hold(false)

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

func _tap(action: StringName) -> void:
	_tap_press(action)
	_tap_release(action)

func _tap_press(action: StringName) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)

func _tap_release(action: StringName) -> void:
	var release: InputEventAction = InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
