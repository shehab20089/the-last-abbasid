extends Node
## Walks Chapter One end to end, spawn through Beat 6 (GDD §6.4, §26 M5).
##
## Every other suite proves a system works in isolation; none proves the
## CHAPTER is completable. A broken trigger twenty minutes into a 90-minute
## owner playthrough wastes the session, so this rehearses the run first:
## teleport along the golden path, fire each beat the way the player would,
## and assert the chapter reaches its ending.
##
## It deliberately teleports rather than walking — this checks that the beats
## FIRE and their state persists, not that the navmesh is walkable, which
## district_test already covers.

const LEVEL_SCENE_PATH: String = "res://scenes/levels/chapter_01/district.tscn"

## Trigger centres, read from district.tscn — not approximate walking spots.
## A narrative zone only fires when the player is actually inside it.
const SPAWN: Vector3 = Vector3(44, 0.05, 30)
const COURTYARD_CHECKPOINT: Vector3 = Vector3(-6, 0.05, 15)
const BURNED_APPROACH: Vector3 = Vector3(-16, 0.05, -10)   # BurnedApproachTrigger
const ARCHIVE_INTERIOR: Vector3 = Vector3(6, 0.05, -6.5)    # ArchiveTrigger
const ELITE_POST: Vector3 = Vector3(-2, 0.05, -24)
## The arena threshold. Crossing it is what wires the Captain's death to the
## chapter ending, so the run must pass THROUGH here, not jump to the boss.
const ARENA_ENTRY: Vector3 = Vector3(-2, 0.05, -32.75)
const BOSS_POST: Vector3 = Vector3(-2, 0.05, -45)

var _failures: int = 0
var _player: PlayerController = null
var _level: Node = null

func _ready() -> void:
	Engine.max_fps = 60
	SaveManager.delete_save()
	GameSession.reset_session_state()
	var scene: PackedScene = load(LEVEL_SCENE_PATH)
	_level = scene.instantiate()
	add_child(_level)
	_run.call_deferred()

func _run() -> void:
	await _test_sequence()
	SaveManager.delete_save()
	GameSession.reset_session_state()
	print("Golden path test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence() -> void:
	await _wait(1.2)  # runtime navmesh bake + spawners
	_player = _level.get_node_or_null("Player") as PlayerController
	_check(_player != null, "player spawns into the district")
	if _player == null:
		return
	_player.health.restore_full()

	# --- Beat 1: the chapter opens.
	_check(_level.get_node_or_null("ChapterIntro") != null, "Beat 1: chapter intro present")

	# --- Beat 2: the wounded soldier sends you west.
	var soldier: Node = _level.get_node_or_null("WoundedSoldier")
	_check(soldier != null, "Beat 2: wounded soldier present")
	if soldier != null and soldier.has_method("interact"):
		soldier.interact(_player)
		await _wait(0.4)
		_check(GameSession.get_world_flag(&"met_wounded_soldier"),
				"Beat 2: talking to the soldier sets his flag")

	# --- Rest at the guard-post checkpoint: the run must be savable mid-chapter.
	await _teleport(COURTYARD_CHECKPOINT)
	var checkpoint: Node = _level.get_node_or_null("GuardPostCheckpoint")
	if checkpoint != null and checkpoint.has_method("interact"):
		checkpoint.interact(_player)
		await _wait(0.5)
		_check(SaveManager.has_save(), "resting at the guard post saves the run")

	# --- Beat 3: crossing into the burned approach.
	await _teleport(BURNED_APPROACH)
	await _wait(0.6)
	_check(GameSession.get_world_flag(&"saw_burned_approach"),
			"Beat 3: burned-approach trigger fires on entry")

	# --- Beat 4: the scholar, then the archive.
	var scholar: Node = _level.get_node_or_null("Scholar")
	_check(scholar != null, "Beat 4: scholar present")
	if scholar != null and scholar.has_method("interact"):
		scholar.interact(_player)
		await _wait(0.4)
		_check(GameSession.get_world_flag(&"scholar_warned"),
				"Beat 4: the scholar's warning is recorded")
	await _teleport(ARCHIVE_INTERIOR)
	await _wait(0.6)
	_check(GameSession.get_world_flag(&"archive_reached"),
			"Beat 4: reaching the archive fires its trigger")

	# --- Beat 5: the elite falls, then the gate opens.
	await _teleport(ELITE_POST)
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		var controller: EnemyController = enemy as EnemyController
		if controller != null and controller.global_position.distance_to(ELITE_POST) < 4.0:
			controller.health.take_damage(9999.0)
	await _wait(0.8)
	var gate: Node = _level.get_node_or_null("GateExamine")
	_check(gate != null, "Beat 5: the sealed gate exists")
	if gate != null and gate.has_method("interact"):
		gate.interact(_player)
		await _wait(1.2)  # deferred navmesh rebake + seal tween
		_check(GameSession.get_world_flag(&"captain_gate_open"),
				"Beat 5: examining the gate after the elite falls opens it")

	# --- Beat 6: the Captain is reachable, and defeating him ends the chapter.
	var spawner: EnemySpawner = _level.get_node_or_null("CaptainSpawner") as EnemySpawner
	_check(spawner != null and spawner.has_living_enemy(),
			"Beat 6: the Captain is waiting beyond the gate")
	# Cross the threshold first — the arena director hooks the boss's death
	# there. Skipping it leaves the chapter unable to end.
	await _teleport(ARENA_ENTRY)
	await _wait(0.6)
	await _teleport(BOSS_POST)
	await _wait(0.5)
	var director: Node = _level.get_node_or_null("CaptainArenaDirector")
	_check(director != null, "Beat 6: arena director present")
	if spawner != null and spawner.has_living_enemy():
		var boss: EnemyController = spawner.current_enemy()
		boss.health.take_damage(99999.0)
		await _wait(1.0)
		_check(GameSession.get_world_flag(&"captain_defeated"),
				"Beat 6: defeating the Captain sets the chapter's ending flag")

	# The whole point of the rehearsal: the run is completable and persists.
	_check(GameSession.get_world_flag(&"met_wounded_soldier") \
			and GameSession.get_world_flag(&"saw_burned_approach") \
			and GameSession.get_world_flag(&"archive_reached") \
			and GameSession.get_world_flag(&"captain_gate_open") \
			and GameSession.get_world_flag(&"captain_defeated"),
			"GOLDEN PATH COMPLETE: every beat fired, spawn through Beat 6")

func _teleport(to: Vector3) -> void:
	_player.global_position = to
	_player.velocity = Vector3.ZERO
	await _wait(0.35)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
