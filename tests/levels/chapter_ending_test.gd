extends Node
## Guards the chapter's terminal state (GDD §6.4 Beat 5–6, §13.4, §22.13) —
## two failures that the rest of the suite reports as green:
##
## 1. Opening the gate must RECONNECT the arena on the navmesh. district_test
##    asserts the seal blocks pathing; nothing asserted that clearing it lets
##    the Captain reach the player. A broken rebake leaves an unfightable boss.
## 2. A defeated Captain must STAY defeated across a full level reload. The
##    defeat flag is the only thing standing between the ending and a boss who
##    resurrects every time the district is re-entered.

const LEVEL_SCENE_PATH: String = "res://scenes/levels/chapter_01/district.tscn"
const GATE_FLAG: StringName = &"captain_gate_open"
const DEFEAT_FLAG: StringName = &"captain_defeated"

const ELITE_POST: Vector3 = Vector3(-2, 0.05, -24)
const BEHIND_SEAL: Vector3 = Vector3(-2, 0.05, -33.5)
const BOSS_POST: Vector3 = Vector3(-2, 0.05, -45)
const PATH_TOLERANCE: float = 1.5

var _failures: int = 0

func _ready() -> void:
	Engine.max_fps = 60
	SaveManager.delete_save()
	GameSession.set_world_flag(GATE_FLAG, false)
	GameSession.set_world_flag(DEFEAT_FLAG, false)
	_run.call_deferred()

func _run() -> void:
	await _test_sequence()
	SaveManager.delete_save()
	GameSession.set_world_flag(GATE_FLAG, false)
	GameSession.set_world_flag(DEFEAT_FLAG, false)
	print("Chapter ending test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence() -> void:
	# --- Sealed: the arena island is unreachable, and the boss is alive.
	var level: Node = await _load_level()
	var spawner: EnemySpawner = level.get_node_or_null("CaptainSpawner") as EnemySpawner
	_check(spawner != null, "captain spawner present")
	if spawner == null:
		return
	_check(spawner.has_living_enemy(), "captain spawns while undefeated")
	_check(not _path_reaches(ELITE_POST, BEHIND_SEAL), "arena is sealed off before the gate opens")

	# --- Open the gate the way the game does, then the navmesh must reconnect.
	var gate: GateExamine = _find_gate(level)
	_check(gate != null, "gate interactable present")
	if gate != null:
		# The elite guards the gate; clear the post so the gate actually opens
		# instead of returning its hint.
		for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
			var controller: EnemyController = enemy as EnemyController
			if controller != null and controller.global_position.distance_to(ELITE_POST) < 3.0:
				controller.health.take_damage(9999.0)
		await _wait(0.6)
		gate.interact(null)
		await _wait(1.2)  # deferred rebake + tween
		_check(GameSession.get_world_flag(GATE_FLAG), "opening the gate sets its world flag")
		_check(_path_reaches(ELITE_POST, BEHIND_SEAL),
				"navmesh rebake reconnects the arena so the boss can be reached")
		_check(_path_reaches(BEHIND_SEAL, BOSS_POST), "the arena floor itself is navigable")

	# --- Defeat the Captain, then reload the district from scratch.
	GameSession.set_world_flag(DEFEAT_FLAG, true)
	GameSession.save_now()
	_check(SaveManager.has_save(), "defeat is written to the save")
	level.queue_free()
	await _wait(0.4)

	var reloaded: Node = await _load_level()
	var reloaded_spawner: EnemySpawner = reloaded.get_node_or_null("CaptainSpawner") as EnemySpawner
	_check(reloaded_spawner != null, "captain spawner present after reload")
	if reloaded_spawner != null:
		_check(not reloaded_spawner.has_living_enemy(),
				"a defeated captain stays defeated across a level reload")
	# The gate must also still read as open, or the player is re-sealed out of
	# an arena whose boss is already gone.
	_check(GameSession.get_world_flag(GATE_FLAG), "the opened gate stays open across the reload")

	# --- And the flags must survive a real save -> load round trip, not just
	# the in-memory session: a fresh session must not inherit them, and
	# reapplying the save must bring them back.
	GameSession.reset_session_state()
	_check(not GameSession.get_world_flag(DEFEAT_FLAG),
			"a fresh session starts with the captain undefeated")
	var data: Dictionary = SaveManager.load_game()
	_check(not data.is_empty(), "save loads back")
	GameSession.apply_save_data(data)
	_check(GameSession.get_world_flag(DEFEAT_FLAG),
			"defeat survives a save/load round trip")
	_check(GameSession.get_world_flag(GATE_FLAG),
			"the open gate survives a save/load round trip")

func _load_level() -> Node:
	var scene: PackedScene = load(LEVEL_SCENE_PATH)
	var level: Node = scene.instantiate()
	add_child(level)
	await _wait(1.0)  # runtime navmesh bake + spawners
	return level

func _find_gate(root: Node) -> GateExamine:
	var found: Array[Node] = root.find_children("*", "Area3D", true, false)
	for node: Node in found:
		var gate: GateExamine = node as GateExamine
		if gate != null:
			return gate
	return null

## True when the navmesh actually connects the two points (the path's end
## lands on the target rather than stopping at a wall).
func _path_reaches(from: Vector3, to: Vector3) -> bool:
	var map: RID = get_viewport().world_3d.navigation_map
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, from, to, true)
	if path.is_empty():
		return false
	var end: Vector3 = path[path.size() - 1]
	return Vector2(end.x, end.z).distance_to(Vector2(to.x, to.z)) < PATH_TOLERANCE

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
