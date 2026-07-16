extends Node
## Automated test for the M5 district graybox (GDD §14.1): the ten areas
## connect end to end on the baked navmesh (including the mandatory rooftop
## ramp route into the burned approach), the full Chapter One roster is
## placed with exactly one elite guarding the final gate (§11.3 limited
## use), three checkpoints and the archive shortcut door exist, the
## Captain's arena stays sealed until M6, and the death/retry loop lands on
## the safe-courtyard checkpoint (§7.3).

const LEVEL_SCENE_PATH: String = "res://scenes/levels/chapter_01/district.tscn"

const SPAWN: Vector3 = Vector3(44, 0.05, 30)
const COURTYARD_CHECKPOINT: Vector3 = Vector3(-6, 0.05, 15)
const COURTYARD_STAND: Vector3 = Vector3(-6, 0.05, 15.8)
const COURTYARD_RESPAWN: Vector3 = Vector3(-6, 0.05, 16.2)
const BURNED_APPROACH: Vector3 = Vector3(-10, 0.05, -8)
const ELITE_POST: Vector3 = Vector3(-2, 0.05, -24)
const BOSS_POST: Vector3 = Vector3(-2, 0.05, -45)
const ARCHIVE_INTERIOR: Vector3 = Vector3(12, 0.05, -7)
const BEHIND_SEAL: Vector3 = Vector3(-2, 0.05, -33.5)
const DOOR_STAND: Vector3 = Vector3(18.8, 0.05, -7)

var _failures: int = 0
var _player: PlayerController = null
var _map: RID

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
	print("District test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(level: Node) -> void:
	_player = level.get_node_or_null("Player") as PlayerController
	if _player == null:
		_check(false, "player found in level")
		return
	_map = (level as Node3D).get_world_3d().navigation_map
	await _wait(1.0)

	# --- Landmarks and services (§14.1 layout beats).
	_check(level.get_node_or_null("GuardPostCheckpoint") != null \
			and level.get_node_or_null("SafeCourtyardCheckpoint") != null \
			and level.get_node_or_null("FinalGateCheckpoint") != null, "three checkpoints present")
	_check(level.get_node_or_null("ArchiveShortcutDoor") != null, "archive shortcut door present")
	_check(level.get_node_or_null("Geometry/ArenaSeal") != null \
			and level.get_node_or_null("SealLabel") != null,
			"the captain's arena gate starts sealed and labeled")
	_check(level.get_node_or_null("CaptainSpawner") != null \
			and level.get_node_or_null("CaptainArenaDirector") != null,
			"the boss arena is staffed and directed (13.4)")
	_check(level.get_node_or_null("PauseMenu") != null \
			and level.get_node_or_null("PlayerHud") != null, "UI layers present")
	_check(level.get_node_or_null("WindAmbience") != null \
			and level.get_node_or_null("DustBurned") != null, "temporary ambience and effects present")

	# --- Full roster (§11.1-11.3, §13): five light, one armored, one elite,
	# and the Captain behind the sealed gate.
	var enemies: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
	_check(enemies.size() == 8, "eight enemies spawned (%d)" % enemies.size())
	var lights: int = 0
	var armored_count: int = 0
	var elites: Array[EnemyController] = []
	var bosses: Array[EnemyController] = []
	for node: Node in enemies:
		var enemy: EnemyController = node as EnemyController
		if enemy == null:
			continue
		if enemy.profile.phase_two_threshold > 0.0:
			bosses.append(enemy)
		elif enemy.profile.punishes_healing:
			elites.append(enemy)
		elif enemy.profile.poise > 0.0:
			armored_count += 1
		else:
			lights += 1
	_check(lights == 5, "five light soldiers at their posts (%d)" % lights)
	_check(armored_count == 1, "one armored soldier in the burned approach (%d)" % armored_count)
	_check(elites.size() == 1, "exactly one elite - limited use, GDD 11.3 (%d)" % elites.size())
	_check(elites.size() == 1 and elites[0].global_position.distance_to(ELITE_POST) < 1.5,
			"the elite guards the final gate")
	_check(bosses.size() == 1 and bosses[0].global_position.distance_to(BOSS_POST) < 1.5,
			"the Captain waits alone in the arena")

	# --- Golden-path connectivity on the baked navmesh.
	var baked: bool = await _poll(8.0, func() -> bool:
		return _path_reaches(SPAWN, COURTYARD_CHECKPOINT))
	_check(baked, "navmesh connects spawn to the safe courtyard (yard, alley, market)")
	_check(_path_reaches(COURTYARD_CHECKPOINT, BURNED_APPROACH),
			"navmesh crosses the rooftop ramps into the burned approach")
	_check(_path_reaches(BURNED_APPROACH, ELITE_POST),
			"navmesh reaches the final gate courtyard")
	_check(_path_reaches(COURTYARD_CHECKPOINT, ARCHIVE_INTERIOR),
			"navmesh reaches the archive annex")
	_check(not _path_reaches(ELITE_POST, BEHIND_SEAL),
			"the sealed gate blocks pathing into the captain's arena")

	# --- Rest at the safe-courtyard checkpoint registers and saves.
	var rested: bool = false
	for _attempt: int in range(6):
		_player.health.restore_full()
		_player.stamina.restore_full()
		_player.global_position = COURTYARD_STAND
		var idle_ok: bool = await _poll(2.5, func() -> bool:
			return _player.state_machine.get_current_state_name() == &"Idle")
		if idle_ok:
			_tap(&"interact")
		rested = await _poll(1.5, func() -> bool:
			return GameSession.checkpoint_id == &"safe_courtyard")
		if rested:
			break
	_check(rested, "resting at the safe-courtyard checkpoint registers it")
	_check(SaveManager.has_save(), "resting saved the game")

	# --- Death/retry loop (§7.3): respawn at the checkpoint, region resets.
	_player.health.take_damage(999.0)
	await _wait(0.2)
	_check(_player.health.is_dead, "player died for the respawn test")
	var respawned: bool = await _poll(5.0, func() -> bool:
		return not _player.health.is_dead \
				and _player.global_position.distance_to(COURTYARD_RESPAWN) < 1.6)
	_check(respawned, "death respawns at the safe-courtyard checkpoint")
	var reset_ok: bool = await _poll(3.0, func() -> bool:
		return get_tree().get_nodes_in_group(&"enemies").size() == 8)
	_check(reset_ok, "respawn reset the district's enemies")

	# --- Archive shortcut door: plugs the corridor until opened (§22.13).
	var space: PhysicsDirectSpaceState3D = _player.get_world_3d().direct_space_state
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			Vector3(18.5, 1.5, -7), Vector3(23.0, 1.5, -7), 1)
	var hit_before: Dictionary = space.intersect_ray(ray)
	_check(not hit_before.is_empty(), "closed archive door blocks the corridor")
	var door: ShortcutDoor = level.get_node("ArchiveShortcutDoor") as ShortcutDoor
	var opened: bool = false
	for _attempt: int in range(6):
		_player.health.restore_full()
		_player.stamina.restore_full()
		_player.global_position = DOOR_STAND
		var idle_ok: bool = await _poll(2.5, func() -> bool:
			return _player.state_machine.get_current_state_name() == &"Idle")
		if idle_ok:
			_tap(&"interact")
		opened = await _poll(1.0, func() -> bool:
			return door.is_open)
		if opened:
			break
	_check(opened, "archive shortcut door opens")
	_check(GameSession.get_world_flag(&"archive_shortcut_open"), "shortcut flag set for persistence")
	await _wait(0.3)
	var hit_after: Dictionary = space.intersect_ray(ray)
	_check(hit_after.is_empty(), "opened door clears the shortcut route")

func _path_reaches(from: Vector3, to: Vector3) -> bool:
	var path: PackedVector3Array = NavigationServer3D.map_get_path(_map, from, to, true)
	if path.is_empty():
		return false
	var end: Vector3 = path[path.size() - 1]
	return Vector2(end.x, end.z).distance_to(Vector2(to.x, to.z)) < 1.5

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
