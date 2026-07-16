extends Node
## Automated test for the M5 elite guard (GDD §11.3): chains a readable
## two-hit combo, punishes healing through its cooldown at lunge range,
## carries mid-tier poise (shrugs one light hit, staggers on the second),
## and recovers from being parried faster than rank-and-file soldiers.
## The elite is spawned programmatically — it debuts in levels with the
## district graybox ("limited use so it remains meaningful").

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"
const ELITE_SCENE_PATH: String = "res://scenes/enemies/elite_guard/elite_guard.tscn"
const ELITE_SPAWN: Vector3 = Vector3(14, 0.05, -12)

var _failures: int = 0
var _player: PlayerController = null
var _hit_times_ms: Array[int] = []

func _ready() -> void:
	Engine.max_fps = 60
	var arena_scene: PackedScene = load(ARENA_SCENE_PATH)
	var arena: Node = arena_scene.instantiate()
	add_child(arena)
	_run.call_deferred(arena)

func _run(arena: Node) -> void:
	await _test_sequence(arena)
	print("Elite guard test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	_player = arena.get_node_or_null("Player") as PlayerController
	if _player == null:
		_check(false, "player found in arena")
		return
	_player.receiver.hit_received.connect(func(result: DamageResult) -> void:
		if result.health_damage > 0.0:
			_hit_times_ms.append(Time.get_ticks_msec())
	)

	await _wait(0.8)
	var elite: EnemyController = (load(ELITE_SCENE_PATH) as PackedScene).instantiate() as EnemyController
	arena.add_child(elite)
	elite.global_position = ELITE_SPAWN
	elite.rotation.y = PI  # face south, toward the test positions
	await _wait(0.4)
	_check(elite.profile.display_name == "Elite Guard" and elite.profile.combo_chance >= 1.0,
			"elite spawned with its profile")

	# --- Two-hit combo: both hits land close together on a passive player.
	_player.global_position = ELITE_SPAWN + Vector3(0, 0, 2.0)
	_player.rotation.y = 0.0
	_hit_times_ms.clear()
	var combo_landed: bool = await _poll(6.0, func() -> bool:
		return _hit_times_ms.size() >= 2)
	var combo_gap_ok: bool = false
	if combo_landed:
		var gap_ms: int = _hit_times_ms[1] - _hit_times_ms[0]
		combo_gap_ok = gap_ms < 1600
	_check(combo_landed, "elite lands two hits on a passive player")
	_check(combo_gap_ok, "the second hit chains as a combo (gap under 1.6s)")

	# --- Healing punish: drink at lunge range while the elite is on cooldown.
	_player.health.restore_full()
	_player.health.take_damage(40.0)  # missing health so the heal is allowed
	_player.global_position = elite.global_position + Vector3(0, 0, 3.4)
	_player.rotation.y = 0.0
	var idle_ok: bool = await _poll(2.5, func() -> bool:
		return _player.state_machine.get_current_state_name() == &"Idle")
	if idle_ok:
		_tap(&"heal")
	var punished: bool = await _poll(1.6, func() -> bool:
		return _state(elite) == &"Attack")
	_check(punished, "elite attacks through cooldown to punish the heal")

	# --- Mid-tier poise: one light hit shrugged, the second staggers.
	await _wait(2.2)
	var first_hit_no_stagger: bool = false
	var second_hit_staggered: bool = false
	var first_done: bool = false
	for _attempt: int in range(8):
		_player.health.restore_full()
		_player.stamina.restore_full()
		var ready_ok: bool = await _poll(2.0, func() -> bool:
			return _player.state_machine.get_current_state_name() == &"Idle")
		if not ready_ok or not is_instance_valid(elite) or elite.health.is_dead:
			break
		_player.global_position = elite.global_position + Vector3(0, 0, 1.5)
		_player.rotation.y = 0.0
		var hp_before: float = elite.health.current_health
		_tap(&"attack_light")
		var hit_ok: bool = await _poll(1.0, func() -> bool:
			return is_instance_valid(elite) and elite.health.current_health < hp_before)
		if not hit_ok:
			continue
		if not first_done:
			first_done = true
			await _wait(0.25)
			first_hit_no_stagger = _state(elite) != &"Stagger"
			continue
		if _state(elite) == &"Stagger":
			second_hit_staggered = true
			break
		var staggered_soon: bool = await _poll(0.4, func() -> bool:
			return _state(elite) == &"Stagger")
		if staggered_soon:
			second_hit_staggered = true
			break
	_check(first_hit_no_stagger, "elite shrugs off a single light hit (poise)")
	_check(second_hit_staggered, "second light hit breaks elite poise")

	# --- Parry recovery: shorter punish window than rank-and-file (§11.3).
	await _wait(1.5)
	var parried: bool = false
	var recovery_seconds: float = -1.0
	for _attempt: int in range(5):
		_player.health.restore_full()
		_player.stamina.restore_full()
		var ready_ok: bool = await _poll(2.5, func() -> bool:
			return _player.state_machine.get_current_state_name() == &"Idle")
		if not ready_ok or not is_instance_valid(elite) or elite.health.is_dead:
			break
		_player.global_position = elite.global_position + Vector3(0, 0, 1.8)
		_player.rotation.y = 0.0
		var attacking: bool = await _poll(4.0, func() -> bool:
			return _state(elite) == &"Attack")
		if not attacking:
			continue
		await _wait(0.32)
		_tap_press(&"block_parry")
		var interrupted: bool = await _poll(0.8, func() -> bool:
			return _state(elite) == &"Stagger")
		_tap_release(&"block_parry")
		if not interrupted:
			continue
		parried = true
		var start_ms: int = Time.get_ticks_msec()
		await _poll(2.5, func() -> bool:
			return _state(elite) != &"Stagger")
		recovery_seconds = float(Time.get_ticks_msec() - start_ms) / 1000.0
		break
	_check(parried, "elite swing can be parried")
	_check(parried and recovery_seconds > 0.5 and recovery_seconds < 1.45,
			"elite recovers from a parry faster than soldiers (%.2fs)" % recovery_seconds)

	if is_instance_valid(elite):
		elite.queue_free()

func _state(enemy: EnemyController) -> StringName:
	if not is_instance_valid(enemy):
		return &""
	return enemy.state_machine.get_current_state_name()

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
