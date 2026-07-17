extends Node
## Automated test for the animation foundation: the shared HumanoidRig
## builds its clip library, locomotion switches idle/walk from real
## movement, combat states drive their clips (swing / heavy_swing /
## block_pose / dodge_roll / death_fall), actions release back to
## locomotion, enemies share the same rig, and respawn resumes locomotion
## after the held death pose.

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"

var _failures: int = 0
var _player: PlayerController = null

func _ready() -> void:
	Engine.max_fps = 60
	var arena_scene: PackedScene = load(ARENA_SCENE_PATH)
	var arena: Node = arena_scene.instantiate()
	add_child(arena)
	_run.call_deferred(arena)

func _run(arena: Node) -> void:
	await _test_sequence(arena)
	print("Rig animation test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	_player = arena.get_node_or_null("Player") as PlayerController
	if _player == null:
		_check(false, "player found in arena")
		return
	_player.stamina.regen_rate = 200.0

	await _wait(0.6)
	# The AnimationPlayer sits directly under the mannequin rig but is nested
	# inside an imported visual scene — find it recursively so the test holds
	# for whichever visual the player uses.
	var found: Array[Node] = _player.rig.find_children("*", "AnimationPlayer", true, false)
	var animation_player: AnimationPlayer = found[0] as AnimationPlayer if not found.is_empty() else null
	_check(animation_player != null and animation_player.has_animation(&"walk") \
			and animation_player.has_animation(&"heavy_swing"), "rig serves the clip library")
	_check(_player.rig.get_current_clip() == &"idle", "idle clip at rest")

	# --- Locomotion.
	Input.action_press(&"move_forward")
	await _wait(0.6)
	_check(_player.rig.get_current_clip() == &"walk", "walk clip while moving")
	Input.action_release(&"move_forward")
	await _wait(0.6)
	_check(_player.rig.get_current_clip() == &"idle", "returns to idle clip")

	# --- Light attack drives the swing clip, then releases.
	_tap(&"attack_light")
	var swing_seen: bool = await _poll(0.4, func() -> bool:
		return _player.rig.get_current_clip() == &"swing" and _player.rig.is_action_active())
	_check(swing_seen, "light attack plays the swing clip")
	await _wait(1.0)
	_check(not _player.rig.is_action_active() and _player.rig.get_current_clip() == &"idle",
			"action releases back to locomotion")

	# --- Heavy attack uses the heavy clip.
	_tap(&"attack_heavy")
	var heavy_seen: bool = await _poll(0.5, func() -> bool:
		return _player.rig.get_current_clip() == &"heavy_swing")
	_check(heavy_seen, "heavy attack plays the heavy swing clip")
	await _wait(1.5)

	# --- Block pose while holding, cleared on release.
	_tap_press(&"block_parry")
	var block_seen: bool = await _poll(0.4, func() -> bool:
		return _player.rig.get_current_clip() == &"block_pose")
	_check(block_seen, "blocking holds the block pose")
	_tap_release(&"block_parry")
	await _wait(0.4)
	_check(_player.rig.get_current_clip() != &"block_pose", "block pose clears on release")

	# --- Dodge clip.
	_tap(&"dodge")
	var dodge_seen: bool = await _poll(0.3, func() -> bool:
		return _player.rig.get_current_clip() == &"dodge_roll")
	_check(dodge_seen, "dodge plays the roll clip")
	await _wait(0.7)

	# --- Enemies share the rig.
	var soldier: EnemyController = get_tree().get_first_node_in_group(&"enemies") as EnemyController
	var soldier_rig_ok: bool = soldier != null and soldier.rig != null \
			and (soldier.rig.get_node("AnimationPlayer") as AnimationPlayer).has_animation(&"swing")
	_check(soldier_rig_ok, "enemy uses the shared rig and library")

	# --- Death holds the fall pose; respawn resumes locomotion.
	var context: DamageContext = DamageContext.new()
	context.attack_id = &"test_kill"
	context.damage = 999.0
	_player.receiver.receive_hit(context)
	var death_seen: bool = await _poll(0.5, func() -> bool:
		return _player.rig.get_current_clip() == &"death_fall")
	_check(death_seen, "death plays the fall clip")
	await _wait(1.4)
	_check(_player.rig.get_current_clip() == &"death_fall" and _player.rig.is_action_active(),
			"death pose is held")
	await _wait(1.4)
	_check(not _player.health.is_dead and not _player.rig.is_action_active(),
			"respawn releases the death pose to locomotion")

func _poll(timeout_seconds: float, predicate: Callable) -> bool:
	var elapsed: float = 0.0
	while elapsed < timeout_seconds:
		if predicate.call():
			return true
		await _wait(0.05)
		elapsed += 0.05
	return predicate.call()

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
