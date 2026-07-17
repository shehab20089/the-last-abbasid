extends Node
## Automated movement smoke test (GDD §25.1 test-scene strategy).
## Instances the movement arena, simulates input, and prints PASS/FAIL lines,
## then quits. Run this scene directly (F6 / `run_project` with this scene).
## Runs at a non-default fps cap so delta bugs surface as wrong speeds.

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"

var _failures: int = 0

func _ready() -> void:
	Engine.max_fps = 45
	var arena_scene: PackedScene = load(ARENA_SCENE_PATH)
	var arena: Node = arena_scene.instantiate()
	add_child(arena)
	_run.call_deferred(arena)

func _run(arena: Node) -> void:
	await _test_sequence(arena)
	print("Movement smoke test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	var player: PlayerController = arena.get_node_or_null("Player") as PlayerController
	if player == null:
		_check(false, "Player node found in arena")
		return

	await _wait(0.6)
	_check(player.is_on_floor(), "player settles on the floor")
	_check(player.state_machine.get_current_state_name() == &"Idle", "starts in Idle")

	var start_z: float = player.global_position.z
	Input.action_press(&"move_forward")
	await _wait(1.5)
	_check(player.state_machine.get_current_state_name() == &"Move", "Move state while walking")
	_check(absf(player.get_horizontal_speed() - player.stats.move_speed) < 0.6,
			"walk speed reaches move_speed (got %.2f)" % player.get_horizontal_speed())

	Input.action_press(&"sprint")
	await _wait(1.0)
	_check(player.state_machine.get_current_state_name() == &"Sprint", "Sprint state while sprinting")
	_check(absf(player.get_horizontal_speed() - player.stats.sprint_speed) < 0.8,
			"sprint speed reaches sprint_speed (got %.2f)" % player.get_horizontal_speed())

	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await _wait(1.0)
	_check(player.state_machine.get_current_state_name() == &"Idle", "returns to Idle after input release")
	_check(player.get_horizontal_speed() < 0.1, "decelerates to a standstill")
	_check(start_z - player.global_position.z > 5.0,
			"traveled forward (%.1f m)" % (start_z - player.global_position.z))

	var hud: CanvasLayer = arena.get_node("PlayerHud") as CanvasLayer
	var marker: Control = hud.get_node("%LockOnMarker") as Control
	_check(not marker.visible, "lock-on marker hidden while unlocked")

	var lock_event: InputEventAction = InputEventAction.new()
	lock_event.action = &"lock_on"
	lock_event.pressed = true
	Input.parse_input_event(lock_event)
	await _wait(0.3)
	_check(player.targeting.is_locked(), "lock-on acquires a target")
	if player.targeting.is_locked():
		_check(player.targeting.current_target.name == &"DummyA", "locked target is the nearest dummy (DummyA)")
		_check(marker.visible, "lock-on marker shows over the target (§17.1, §18)")
		var camera: Camera3D = get_viewport().get_camera_3d()
		var anchor: Vector3 = player.targeting.current_target.global_position \
				+ Vector3(0.0, hud.LOCK_MARKER_HEIGHT, 0.0)
		var expected: Vector2 = camera.unproject_position(anchor)
		_check(marker.position.distance_to(expected) < 8.0,
				"marker tracks the target on screen (off by %.1f px)" % marker.position.distance_to(expected))
		Input.parse_input_event(lock_event)
		await _wait(0.2)
		_check(not player.targeting.is_locked() and not marker.visible,
				"marker hides when lock-on releases")

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
