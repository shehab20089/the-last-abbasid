extends Node
## The actual title-flow test logic. Lives directly under the tree root so
## it survives change_scene_to_file (which frees the current scene). Spawned
## by title_flow_test.gd.
## Covers GDD §17.2 + §25.3 against the REAL gameplay scene (the courtyard
## slice): continue gated on a valid save, new game creates fresh state,
## return-to-title confirmation, and continue spawning the player at the
## saved checkpoint with world flags applied.

const GAMEPLAY_SCENE_NAME: String = "CourtyardSlice"
const LEVEL_SPAWN: Vector3 = Vector3(14, 0.05, 15)
const CHECKPOINT_RESPAWN: Vector3 = Vector3(10, 0.05, 14.7)
const CHECKPOINT_STAND: Vector3 = Vector3(10, 0.05, 14.3)
const DOOR_STAND: Vector3 = Vector3(10, 0.05, 5.3)

var _failures: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _run() -> void:
	await _test_sequence()
	SaveManager.delete_save()
	print("Title flow test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence() -> void:
	SaveManager.delete_save()
	SceneRouter.change_scene(GameSession.TITLE_SCENE)
	await _wait(0.5)
	var title: Node = get_tree().current_scene
	_check(title != null and title.name == "TitleScreen", "title screen loads")
	var continue_button: Button = title.get_node("%ContinueButton") as Button
	_check(continue_button != null and continue_button.disabled, "continue disabled without a save")

	# --- New game: fresh state, spawns at the level start.
	(title.get_node("%NewGameButton") as Button).pressed.emit()
	await _wait(1.2)
	var level: Node = get_tree().current_scene
	_check(level != null and level.name == GAMEPLAY_SCENE_NAME, "new game enters the courtyard slice")
	_check(GameSession.checkpoint_id == &"" and not GameSession.has_respawn_point,
			"new game starts with fresh session state")
	var player: PlayerController = get_tree().get_first_node_in_group(&"player") as PlayerController
	_check(player != null and player.global_position.distance_to(LEVEL_SPAWN) < 1.5,
			"new game spawns at the level start")
	var door: ShortcutDoor = level.get_node("CourtyardShortcutDoor") as ShortcutDoor
	_check(door != null and not door.is_open, "new game world starts with the door closed")

	# --- Make progress: rest at the checkpoint, open the shortcut.
	player.global_position = CHECKPOINT_STAND
	await _wait(0.25)
	_tap(&"interact")
	await _wait(0.4)
	_check(GameSession.checkpoint_id == &"courtyard_entry" and SaveManager.has_save(),
			"rested and saved")
	player.global_position = DOOR_STAND
	await _wait(0.25)
	_tap(&"interact")
	await _wait(0.3)
	_check(door.is_open, "shortcut opened")

	# --- Return to title through the pause menu confirmation (§17.2).
	_tap(&"pause")
	await _wait(0.25)
	_check(GameSession.is_paused, "paused from gameplay")
	var menu: CanvasLayer = level.get_node("PauseMenu") as CanvasLayer
	(menu.get_node("%ReturnToTitleButton") as Button).pressed.emit()
	await _wait(0.1)
	var confirm_panel: PanelContainer = menu.get_node("%ConfirmPanel") as PanelContainer
	_check(confirm_panel.visible, "return-to-title asks for confirmation")
	(menu.get_node("%ConfirmYesButton") as Button).pressed.emit()
	await _wait(1.0)
	title = get_tree().current_scene
	_check(title != null and title.name == "TitleScreen", "confirmed return lands on the title")
	_check(not GameSession.is_paused and not get_tree().paused, "unpaused on the title screen")

	# --- Continue: enabled now, spawns at the saved checkpoint (§25.3).
	continue_button = title.get_node("%ContinueButton") as Button
	_check(continue_button != null and not continue_button.disabled, "continue enabled with a valid save")
	continue_button.pressed.emit()
	await _wait(1.4)
	level = get_tree().current_scene
	_check(level != null and level.name == GAMEPLAY_SCENE_NAME, "continue enters the courtyard slice")
	player = get_tree().get_first_node_in_group(&"player") as PlayerController
	var at_checkpoint: bool = player != null \
			and player.global_position.distance_to(CHECKPOINT_RESPAWN) < 1.6 \
			and player.global_position.distance_to(LEVEL_SPAWN) > 3.0
	_check(at_checkpoint, "continue spawns the player at the saved checkpoint")
	_check(GameSession.checkpoint_id == &"courtyard_entry" and GameSession.has_respawn_point,
			"continue restored the checkpoint state")
	door = level.get_node("CourtyardShortcutDoor") as ShortcutDoor
	_check(door != null and door.is_open, "continue re-applied world flags (door open)")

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
