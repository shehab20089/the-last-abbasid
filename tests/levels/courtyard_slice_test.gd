extends Node
## Automated test for the M4 courtyard vertical slice: both enemy types
## spawn at their posts, the armored soldier's poise shrugs off single light
## hits but breaks under pressure and heavy hits (GDD §11.2), slain enemies
## stay down in level mode until a checkpoint rest restores the region
## (§7.3/§14.4 — the death/retry loop), and the ambience nodes exist.

const LEVEL_SCENE_PATH: String = "res://scenes/levels/chapter_01/courtyard_slice.tscn"
const LIGHT_POST_A: Vector3 = Vector3(-7, 0.05, 6)
const CHECKPOINT_STAND: Vector3 = Vector3(10, 0.05, 14.3)

var _failures: int = 0
var _player: PlayerController = null

func _ready() -> void:
	Engine.max_fps = 60
	SaveManager.delete_save()
	var level_scene: PackedScene = load(LEVEL_SCENE_PATH)
	var level: Node = level_scene.instantiate()
	add_child(level)
	_run.call_deferred(level)

func _run(level: Node) -> void:
	await _test_sequence(level)
	SaveManager.delete_save()
	print("Courtyard slice test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(level: Node) -> void:
	_player = level.get_node_or_null("Player") as PlayerController
	if _player == null:
		_check(false, "player found in level")
		return

	await _wait(1.0)  # navmesh bake + spawner settle
	_check(level.get_node_or_null("EntryCheckpoint") != null, "checkpoint present")
	_check(level.get_node_or_null("CourtyardShortcutDoor") != null, "shortcut door present")
	_check(level.get_node_or_null("PauseMenu") != null, "pause menu present")
	_check(level.get_node_or_null("WindAmbience") != null \
			and level.get_node_or_null("DustPlaza") != null, "temporary ambience and effects present")

	var enemies: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
	_check(enemies.size() == 3, "three enemies spawned (%d)" % enemies.size())
	var light_count: int = 0
	var armored: EnemyController = null
	for node: Node in enemies:
		var enemy: EnemyController = node as EnemyController
		if enemy == null:
			continue
		if enemy.profile.poise > 0.0:
			armored = enemy
		else:
			light_count += 1
	_check(light_count == 2, "two light soldiers at their posts")
	_check(armored != null, "armored soldier at its post")
	if armored == null:
		return

	# --- Poise (§11.2): one light hit does not stagger; pressure does.
	var first_hit_no_stagger: bool = false
	var pressure_staggered: bool = false
	var first_hit_done: bool = false
	for _attempt: int in range(8):
		_player.health.restore_full()
		_player.stamina.restore_full()
		var ready_ok: bool = await _poll(2.0, func() -> bool:
			return _player.state_machine.get_current_state_name() == &"Idle")
		if not ready_ok:
			continue
		if not is_instance_valid(armored) or armored.health.is_dead:
			break
		_player.global_position = armored.global_position + Vector3(0, 0.05, 1.4)
		_player.rotation.y = 0.0
		var hp_before: float = armored.health.current_health
		_tap(&"attack_light")
		var hit_ok: bool = await _poll(1.0, func() -> bool:
			return is_instance_valid(armored) and armored.health.current_health < hp_before)
		if not hit_ok:
			continue
		if not first_hit_done:
			first_hit_done = true
			await _wait(0.3)
			first_hit_no_stagger = _state(armored) != &"Stagger"
			continue
		if _state(armored) == &"Stagger":
			pressure_staggered = true
			break
		var staggered_soon: bool = await _poll(0.4, func() -> bool:
			return _state(armored) == &"Stagger")
		if staggered_soon:
			pressure_staggered = true
			break
	_check(first_hit_no_stagger, "single light hit does not stagger the armored soldier")
	_check(pressure_staggered, "sustained hits break armored poise")

	# --- A heavy hit staggers through fresh poise immediately (§11.2).
	await _wait(1.4)
	var heavy_staggered: bool = false
	for _attempt: int in range(4):
		_player.health.restore_full()
		_player.stamina.restore_full()
		var ready_ok: bool = await _poll(2.0, func() -> bool:
			return _player.state_machine.get_current_state_name() == &"Idle")
		if not ready_ok or not is_instance_valid(armored) or armored.health.is_dead:
			break
		_player.global_position = armored.global_position + Vector3(0, 0.05, 1.5)
		_player.rotation.y = 0.0
		var hp_before: float = armored.health.current_health
		_tap(&"attack_heavy")
		var hit_ok: bool = await _poll(1.4, func() -> bool:
			return is_instance_valid(armored) and armored.health.current_health < hp_before)
		if hit_ok:
			var staggered_now: bool = _state(armored) == &"Stagger"
			if not staggered_now:
				staggered_now = await _poll(0.4, func() -> bool:
					return _state(armored) == &"Stagger")
			if staggered_now:
				heavy_staggered = true
				break
	_check(heavy_staggered, "a heavy hit staggers the armored soldier immediately")

	# --- Level mode: slain enemies stay down until a rest (§7.3, §14.4).
	var target: EnemyController = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: EnemyController = node as EnemyController
		if enemy != null and enemy.profile.poise == 0.0 \
				and enemy.home_position.distance_to(LIGHT_POST_A) < 1.5:
			target = enemy
			break
	_check(target != null, "market soldier A located")
	if target != null:
		var killed: bool = false
		for _attempt: int in range(16):
			_player.health.restore_full()
			_player.stamina.restore_full()
			if not is_instance_valid(target) or target.health.is_dead:
				killed = true
				break
			_player.global_position = target.global_position + Vector3(0, 0.05, 1.4)
			_player.rotation.y = 0.0
			_tap(&"attack_light")
			await _wait(0.9)
		killed = killed or not is_instance_valid(target) or target.health.is_dead
		_check(killed, "market soldier can be slain")
		await _wait(6.5)
		_check(get_tree().get_nodes_in_group(&"enemies").size() == 2,
				"slain enemies stay down in level mode (no timer respawn)")
		# Survivors may have chased the player here; retry the rest until a
		# tap lands in a calm window (flinches rightly eat input).
		var restored: bool = false
		for _attempt: int in range(6):
			_player.health.restore_full()
			_player.stamina.restore_full()
			_player.global_position = CHECKPOINT_STAND
			var idle_ok: bool = await _poll(2.5, func() -> bool:
				return _player.state_machine.get_current_state_name() == &"Idle")
			if idle_ok:
				_tap(&"interact")
			restored = await _poll(2.0, func() -> bool:
				return get_tree().get_nodes_in_group(&"enemies").size() == 3)
			if restored:
				break
		_check(restored, "checkpoint rest restores the fallen (death/retry loop)")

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
