extends Node
## Automated test for the M3 light soldier (GDD §26 M3 exit criteria):
## guards its post, cannot see through obstacles (LOS ray), aggros on sight,
## closes to combat range via navigation, lands a telegraphed attack, gets
## staggered by player hits, is interrupted + punished when parried, dies
## once and cleans up, the test spawner replaces it, and after losing the
## player it returns to its post and resets.
## Runtime ~35 s. Simulated input through the real input pipeline.

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"
const POST_POSITION: Vector3 = Vector3(-8, 0.05, -10)

var _failures: int = 0
var _last_player_result: DamageResult = null

var _player: PlayerController = null

func _ready() -> void:
	Engine.max_fps = 60
	var arena_scene: PackedScene = load(ARENA_SCENE_PATH)
	var arena: Node = arena_scene.instantiate()
	add_child(arena)
	_run.call_deferred(arena)

func _run(arena: Node) -> void:
	await _test_sequence(arena)
	print("Light soldier test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	_player = arena.get_node_or_null("Player") as PlayerController
	if _player == null:
		_check(false, "player found in arena")
		return
	_player.receiver.hit_received.connect(func(result: DamageResult) -> void:
		_last_player_result = result
	)

	await _wait(0.8)  # navmesh bake + spawn settle
	var soldier: EnemyController = _get_soldier()
	_check(soldier != null, "spawner produced a light soldier")
	if soldier == null:
		return
	_check(_state(soldier) == &"Guard", "soldier starts guarding its post")

	# --- Line of sight: occluded player must not aggro (§12.2, M3 exit).
	soldier.rotation.y = PI  # face +Z, toward the pillar corridor
	_player.global_position = Vector3(-4.7, 0.05, 0)  # behind the pillar
	await _wait(1.2)
	_check(_state(soldier) == &"Guard", "player behind the pillar is not seen")

	# --- Sight aggro and approach.
	_player.global_position = Vector3(-8, 0.05, -6)  # open ground, in view
	var aggroed: bool = await _poll(3.0, func() -> bool:
		return _state(soldier) != &"Guard")
	_check(aggroed, "soldier aggros on sight")
	var closed: bool = await _poll(6.0, func() -> bool:
		return soldier.distance_to_player() <= 2.6)
	_check(closed, "soldier navigates into combat range")

	# --- The soldier attacks: a passive player gets hit.
	var hit_landed: bool = await _poll(7.0, func() -> bool:
		return _player.health.current_health < 100.0)
	_check(hit_landed, "soldier attack lands on a passive player")
	_check(_last_player_result != null and _last_player_result.context != null \
			and _last_player_result.context.attack_id == &"soldier_slash",
			"hit came from soldier_slash")

	# --- Player hits stagger the light soldier (§11.1 pressure-vulnerable).
	# The soldier fights back now, so the player may be mid-flinch (input is
	# rightly ignored then) — wait for Idle and retry on unlucky interleaving.
	var soldier_damaged: bool = false
	var soldier_staggered: bool = false
	for _attempt: int in range(4):
		_player.health.restore_full()
		var player_ready: bool = await _poll(2.0, func() -> bool:
			return _player.state_machine.get_current_state_name() == &"Idle")
		if not player_ready:
			continue
		_player.global_position = soldier.global_position + Vector3(0, 0.05, 1.3)
		_player.rotation.y = 0.0
		var soldier_hp_before: float = soldier.health.current_health
		_tap(&"attack_light")
		var hit_ok: bool = await _poll(1.0, func() -> bool:
			return soldier.health.current_health < soldier_hp_before)
		if hit_ok:
			soldier_damaged = true
			soldier_staggered = _state(soldier) == &"Stagger"
			if not soldier_staggered:
				soldier_staggered = await _poll(0.4, func() -> bool:
					return _state(soldier) == &"Stagger")
			break
	_check(soldier_damaged, "player hit damages the soldier")
	_check(soldier_staggered, "player hit staggers the soldier")

	# --- Parry interrupts the soldier's swing (§10.2 punish opening).
	var attacking: bool = await _poll(6.0, func() -> bool:
		return _state(soldier) == &"Attack")
	_check(attacking, "soldier commits to an attack")
	if attacking:
		await _wait(0.4)  # startup is 0.5 s; parry window is 0.16 s from press
		_tap_press(&"block_parry")
		var interrupted: bool = await _poll(1.0, func() -> bool:
			return _state(soldier) == &"Stagger")
		_check(interrupted, "parried swing interrupts the soldier")
		_check(_last_player_result != null and _last_player_result.was_parried,
				"player parry registered")
		_tap_release(&"block_parry")

	# --- Kill, cleanup, and spawner replacement.
	var died: bool = false
	for _i: int in range(14):
		_player.health.restore_full()
		if not is_instance_valid(soldier) or soldier.health.is_dead:
			died = true
			break
		_player.global_position = soldier.global_position + Vector3(0, 0.05, 1.3)
		_player.rotation.y = 0.0
		_tap(&"attack_light")
		await _wait(0.85)
	died = died or (is_instance_valid(soldier) and soldier.health.is_dead)
	_check(died, "soldier dies under sustained attack")
	if is_instance_valid(soldier):
		_check(not soldier.is_in_group(&"lock_on_targets"), "dead soldier left the lock-on group")
	var soldier_id: int = soldier.get_instance_id()
	var corpse_gone: bool = await _poll(6.0, func() -> bool:
		return instance_from_id(soldier_id) == null)
	_check(corpse_gone, "corpse is cleaned up")
	var respawned: bool = await _poll(8.0, func() -> bool:
		return _get_soldier() != null)
	_check(respawned, "spawner replaced the soldier")

	# --- Return to post and reset after losing the player (M3 exit).
	var replacement: EnemyController = _get_soldier()
	if replacement == null:
		return
	_player.health.restore_full()
	_player.global_position = Vector3(-8, 0.05, -14)  # in front (faces -Z)
	var re_aggroed: bool = await _poll(4.0, func() -> bool:
		return _state(replacement) != &"Guard")
	_check(re_aggroed, "replacement soldier aggros")
	var left_post: bool = await _poll(6.0, func() -> bool:
		return replacement.global_position.distance_to(POST_POSITION) > 1.5)
	_check(left_post, "soldier physically leaves its post while chasing")
	_player.global_position = Vector3(0, 0.05, 18)  # far beyond sight
	var went_home: bool = await _poll(14.0, func() -> bool:
		return _state(replacement) == &"Guard" \
				and replacement.global_position.distance_to(POST_POSITION) < 1.4)
	_check(went_home, "soldier returns to its post and guards")
	_check(replacement.health.current_health == replacement.health.max_health,
			"reset restored the soldier's health")

func _get_soldier() -> EnemyController:
	return get_tree().get_first_node_in_group(&"enemies") as EnemyController

func _state(soldier: EnemyController) -> StringName:
	if not is_instance_valid(soldier):
		return &""
	return soldier.state_machine.get_current_state_name()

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
