extends Node
## Integration test for the checkpoint loop (GDD §7.3, §14.4, §9.5):
## the interaction detector finds/loses the checkpoint, resting saves +
## restores + resets enemies, death respawns at the checkpoint (not the
## level spawn), and the save file holds the checkpoint id.

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"
const CHECKPOINT_POSITION: Vector3 = Vector3(5, 0.05, 10)
const ARENA_SPAWN: Vector3 = Vector3(0, 0.05, 8)

var _failures: int = 0
var _player: PlayerController = null

func _ready() -> void:
	Engine.max_fps = 60
	SaveManager.delete_save()
	var arena_scene: PackedScene = load(ARENA_SCENE_PATH)
	var arena: Node = arena_scene.instantiate()
	add_child(arena)
	_run.call_deferred(arena)

func _run(arena: Node) -> void:
	await _test_sequence(arena)
	SaveManager.delete_save()
	print("Checkpoint test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	_player = arena.get_node_or_null("Player") as PlayerController
	var checkpoint: Checkpoint = arena.get_node_or_null("Checkpoint") as Checkpoint
	if _player == null or checkpoint == null:
		_check(false, "player and checkpoint found in arena")
		return

	await _wait(0.8)
	_check(not GameSession.has_respawn_point, "no respawn point before resting (fresh session)")

	# --- Detector finds the checkpoint.
	_player.global_position = checkpoint.global_position + Vector3(0, 0, 0.6)
	await _wait(0.25)
	_check(_player.interaction.current == checkpoint, "detector finds the checkpoint in range")

	# --- Rest: registers checkpoint, saves, restores health, resets enemies.
	_player.health.take_damage(30.0)
	var soldier: EnemyController = get_tree().get_first_node_in_group(&"enemies") as EnemyController
	if soldier != null:
		soldier.health.take_damage(20.0)
	_tap(&"interact")
	await _wait(0.4)
	_check(GameSession.checkpoint_id == &"arena_checkpoint", "rest registers the checkpoint")
	_check(GameSession.has_respawn_point, "rest sets the respawn point")
	_check(SaveManager.has_save(), "rest wrote a save file")
	_check(_player.health.current_health == 100.0, "rest restored player health")
	var soldier_reset: bool = await _poll(4.0, func() -> bool:
		var current: EnemyController = get_tree().get_first_node_in_group(&"enemies") as EnemyController
		return current != null and is_instance_valid(current) \
				and not current.health.is_dead \
				and current.health.current_health == current.health.max_health)
	_check(soldier_reset, "rest reset enemies to full")

	# --- Leaving range clears the detector (prompt hides, §17.4).
	_player.global_position = ARENA_SPAWN
	await _wait(0.25)
	_check(_player.interaction.current == null, "detector clears when out of range")

	# --- Death respawns at the checkpoint, not the level spawn (§7.3).
	_player.health.take_damage(999.0)
	await _wait(0.3)
	_check(_player.health.is_dead, "player died for the respawn test")
	await _wait(2.6)
	_check(not _player.health.is_dead \
			and _player.state_machine.get_current_state_name() == &"Idle", "player respawned")
	var to_checkpoint: float = _player.global_position.distance_to(CHECKPOINT_POSITION)
	var to_spawn: float = _player.global_position.distance_to(ARENA_SPAWN)
	_check(to_checkpoint < 2.5 and to_spawn > 3.0, "respawned at the checkpoint, not the spawn")

	# --- Save file round-trips the checkpoint id.
	var data: Dictionary = SaveManager.load_game()
	_check(str(data.get("checkpoint_id", "")) == "arena_checkpoint", "save file holds the checkpoint id")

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
