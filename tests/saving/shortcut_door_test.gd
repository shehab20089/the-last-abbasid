extends Node
## Automated test for the persistent shortcut door (GDD §22.13, §7.3, §25.3
## "opened shortcut persists"): opening sets a world flag saved to disk,
## physically unblocks the passage, survives death/respawn, and a freshly
## loaded level re-applies the flag and starts open.

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"
const RAY_FROM: Vector3 = Vector3(13.5, 1.2, 7.15)
const RAY_TO: Vector3 = Vector3(10.5, 1.2, 7.15)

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
	print("Shortcut door test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	_player = arena.get_node_or_null("Player") as PlayerController
	var door: ShortcutDoor = arena.get_node_or_null("AlleyShortcutDoor") as ShortcutDoor
	if _player == null or door == null:
		_check(false, "player and shortcut door found in arena")
		return

	await _wait(0.6)
	_check(not door.is_open, "door starts closed")
	_check(await _passage_blocked(), "closed door blocks the passage")

	# --- Open it via the interaction interface.
	_player.global_position = Vector3(13.4, 0.05, 7.15)
	await _wait(0.25)
	_check(_player.interaction.current == door, "detector finds the door")
	_tap(&"interact")
	await _wait(0.3)
	_check(door.is_open, "door opens on interact")
	_check(GameSession.get_world_flag(&"arena_alley_shortcut_open"), "world flag set")
	var saved: Dictionary = SaveManager.load_game()
	var flags: Variant = saved.get("world_flags", {})
	_check(flags is Dictionary and bool((flags as Dictionary).get("arena_alley_shortcut_open", false)),
			"flag written to the save file immediately")
	await _wait(1.4)
	_check(not await _passage_blocked(), "open door no longer blocks the passage")
	_check(_player.interaction.current == null, "opened door is no longer interactable")

	# --- Survives death and respawn (§7.3).
	_player.health.take_damage(999.0)
	await _wait(2.8)
	_check(not _player.health.is_dead, "player respawned")
	_check(door.is_open, "door stays open through death and enemy reset")

	# --- Survives a full level reload driven by the saved flag (§22.13).
	GameSession.world_flags = {}  # simulate a fresh session...
	GameSession.apply_save_data(SaveManager.load_game())  # ...continuing from disk
	_check(GameSession.get_world_flag(&"arena_alley_shortcut_open"), "flag restored from disk")
	var arena_old: Node = get_node("MovementArena")
	arena_old.queue_free()
	await _wait(0.3)
	var arena_fresh: Node = (load(ARENA_SCENE_PATH) as PackedScene).instantiate()
	add_child(arena_fresh)
	await _wait(0.8)
	var door_fresh: ShortcutDoor = arena_fresh.get_node_or_null("AlleyShortcutDoor") as ShortcutDoor
	_check(door_fresh != null and door_fresh.is_open, "reloaded level applies the flag: door starts open")
	_check(not await _passage_blocked(), "reloaded open door does not block")

func _passage_blocked() -> bool:
	await get_tree().physics_frame
	var space: PhysicsDirectSpaceState3D = get_viewport().find_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(RAY_FROM, RAY_TO, 1)
	return not space.intersect_ray(query).is_empty()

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
