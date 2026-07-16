extends Node
## Automated test for the pause menu (GDD §17.2, §25.4): the pause action
## freezes gameplay and play time, the menu shows, resume works both via the
## pause action and via focused-button + ui_accept (controller path), and
## gameplay continues afterward. Mouse-mode swaps are excluded here — they
## are unreliable headless and covered by the manual smoke test.

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"

var _failures: int = 0

func _ready() -> void:
	Engine.max_fps = 60
	var arena_scene: PackedScene = load(ARENA_SCENE_PATH)
	var arena: Node = arena_scene.instantiate()
	add_child(arena)
	_run.call_deferred(arena)

func _run(arena: Node) -> void:
	await _test_sequence(arena)
	print("Pause menu test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	var player: PlayerController = arena.get_node_or_null("Player") as PlayerController
	var menu: CanvasLayer = arena.get_node_or_null("PauseMenu") as CanvasLayer
	if player == null or menu == null:
		_check(false, "player and pause menu found in arena")
		return
	var menu_root: Control = menu.get_node("Root") as Control

	await _wait(0.6)
	_check(not GameSession.is_paused and not menu_root.visible, "starts unpaused, menu hidden")

	# --- Pausing freezes gameplay and play time.
	_tap(&"pause")
	await _wait(0.2)
	_check(GameSession.is_paused and get_tree().paused, "pause action pauses the game")
	_check(menu_root.visible, "pause menu is shown")
	var position_before: Vector3 = player.global_position
	var play_time_before: float = GameSession.play_time_seconds
	Input.action_press(&"move_forward")
	await _wait(0.5)
	Input.action_release(&"move_forward")
	_check(player.global_position.distance_to(position_before) < 0.05, "player frozen while paused")
	_check(GameSession.play_time_seconds == play_time_before, "play time frozen while paused")

	# --- Resume via the focused button + ui_accept (controller path, §25.4).
	_tap(&"ui_accept")
	await _wait(0.2)
	_check(not GameSession.is_paused and not get_tree().paused, "focused Resume button unpauses")
	_check(not menu_root.visible, "menu hidden after resume")

	# --- Toggle via the pause action both ways.
	_tap(&"pause")
	await _wait(0.15)
	_check(GameSession.is_paused, "pause toggles on again")
	_tap(&"pause")
	await _wait(0.15)
	_check(not GameSession.is_paused, "pause toggles off again")

	# --- Gameplay actually continues.
	var moving_from: Vector3 = player.global_position
	Input.action_press(&"move_forward")
	await _wait(0.5)
	Input.action_release(&"move_forward")
	_check(player.global_position.distance_to(moving_from) > 0.5, "gameplay resumes after unpausing")

func _tap(action: StringName) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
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
