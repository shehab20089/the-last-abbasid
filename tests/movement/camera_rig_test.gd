extends Node
## Automated test for the orbit camera (GDD §8.1). The camera owns
## get_yaw_basis(), which is the input basis for EVERY camera-relative move in
## the game, so a broken yaw, an inverted stick sign, a missing pitch clamp or
## a spring arm that stopped colliding all ship silently — none of it is
## covered by the movement or combat suites, which never rotate the camera.
##
## Look input is driven through the stick actions rather than mouse motion:
## _unhandled_input gates on Input.mouse_mode == CAPTURED, which is not
## meaningful headless, while _apply_stick_look runs in _physics_process.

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
	print("Camera rig test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	var rig: CameraRig = arena.get_node_or_null("CameraRig") as CameraRig
	var player: PlayerController = arena.get_node_or_null("Player") as PlayerController
	if rig == null or player == null:
		_check(false, "camera rig and player found in arena")
		return
	await _wait(0.5)

	# --- The basis is yaw-only: pitching must never tilt movement input.
	await _look(&"camera_up", 0.5)
	var pitched_basis: Basis = rig.get_yaw_basis()
	_check(absf(pitched_basis.y.dot(Vector3.UP) - 1.0) < 0.001,
			"pitching leaves the movement basis upright")

	# --- Pitch clamps. Hold far past the limits in both directions.
	await _look(&"camera_up", 2.5)
	var pivot: Node3D = rig.get_node_or_null("PitchPivot") as Node3D
	_check(pivot != null, "pitch pivot exists")
	if pivot != null:
		var high: float = rad_to_deg(pivot.rotation.x)
		_check(high <= rig.pitch_max_degrees + 0.5,
				"pitch clamps at the top (%.1f deg <= %.1f)" % [high, rig.pitch_max_degrees])
		await _look(&"camera_down", 4.0)
		var low: float = rad_to_deg(pivot.rotation.x)
		_check(low >= rig.pitch_min_degrees - 0.5,
				"pitch clamps at the bottom (%.1f deg >= %.1f)" % [low, rig.pitch_min_degrees])

	# --- Yaw actually turns the rig, and the basis follows it.
	var yaw_before: float = rig.rotation.y
	await _look(&"camera_right", 1.0)
	var yaw_after: float = rig.rotation.y
	_check(absf(angle_difference(yaw_before, yaw_after)) > 0.1, "stick look yaws the rig")
	var basis_forward: Vector3 = -rig.get_yaw_basis().z
	var rig_forward: Vector3 = -Basis(Vector3.UP, rig.rotation.y).z
	_check(basis_forward.distance_to(rig_forward) < 0.01,
			"movement basis matches the rig's actual yaw")

	# --- The integration that silently breaks: forward input must follow the
	# camera. With the camera turned, "forward" is a different world direction.
	# Driven through the real action so the test cannot bake in the wrong sign
	# convention (Input.get_vector puts move_forward on -Y).
	Input.action_press(&"move_forward")
	await _wait(0.1)
	var move_input: Vector2 = player.get_move_input()
	Input.action_release(&"move_forward")
	_check(move_input.y < -0.5, "move_forward reads as -Y input")
	var direction: Vector3 = player.get_camera_relative_direction(move_input)
	_check(direction.distance_to(basis_forward) < 0.01,
			"player forward input resolves to camera forward")
	_check(absf(direction.y) < 0.001, "camera-relative movement stays horizontal")

	# --- And the inverse: strafe right must resolve to camera right, or the
	# yaw sign can be wrong in a way forward-only checks would miss.
	Input.action_press(&"move_right")
	await _wait(0.1)
	var strafe_input: Vector2 = player.get_move_input()
	Input.action_release(&"move_right")
	var strafe: Vector3 = player.get_camera_relative_direction(strafe_input)
	_check(strafe.distance_to(rig.get_yaw_basis().x) < 0.01,
			"player right input resolves to camera right")

	# --- Invert-Y is a real setting, not a stored no-op (§17.3).
	var restore_invert: bool = GameSettings.invert_y
	await _look(&"camera_down", 0.4)
	var before_invert: float = pivot.rotation.x if pivot != null else 0.0
	GameSettings.invert_y = not restore_invert
	await _look(&"camera_down", 0.4)
	var after_invert: float = pivot.rotation.x if pivot != null else 0.0
	GameSettings.invert_y = restore_invert
	_check(not is_equal_approx(before_invert, after_invert),
			"invert-Y changes which way the same stick input pitches")

	# --- The spring arm is what stops the camera clipping through walls.
	var arm: SpringArm3D = rig.get_node_or_null("PitchPivot/SpringArm3D") as SpringArm3D
	_check(arm != null, "spring arm exists")
	if arm != null:
		_check(arm.collision_mask != 0, "spring arm still collides with the world")
		_check(arm.spring_length > 0.0, "spring arm has a length")

func _look(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await _wait(seconds)
	Input.action_release(action)
	await _wait(0.1)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
