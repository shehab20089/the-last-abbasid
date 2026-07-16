extends Node
## Automated test for group combat (GDD §11.4): with three soldiers on one
## player, at most ONE enemy is ever committed to an attack at a time, the
## commit token rotates between different fighters, the secondary pressure
## slot gets used, and waiting enemies keep circling instead of freezing.

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"
const SOLDIER_SCENE_PATH: String = "res://scenes/enemies/light_soldier/light_soldier.tscn"
const PLAYER_POSITION: Vector3 = Vector3(-14, 0.05, 8)
const SPAWNS: Array[Vector3] = [
	Vector3(-16, 0.05, 3.5),
	Vector3(-12, 0.05, 3.5),
	Vector3(-14, 0.05, 2),
]
const SAMPLE_STEP: float = 0.05
const WINDOW_SECONDS: float = 14.0

var _failures: int = 0

func _ready() -> void:
	Engine.max_fps = 60
	var arena_scene: PackedScene = load(ARENA_SCENE_PATH)
	var arena: Node = arena_scene.instantiate()
	add_child(arena)
	_run.call_deferred(arena)

func _run(arena: Node) -> void:
	await _test_sequence(arena)
	print("Group combat test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	var player: PlayerController = arena.get_node_or_null("Player") as PlayerController
	var coordinator: EngagementCoordinator = arena.get_node_or_null("EngagementCoordinator") as EngagementCoordinator
	if player == null or coordinator == null:
		_check(false, "player and coordinator found in arena")
		return

	await _wait(0.8)
	player.global_position = PLAYER_POSITION
	player.rotation.y = 0.0
	var squad: Array[EnemyController] = []
	var soldier_scene: PackedScene = load(SOLDIER_SCENE_PATH)
	for spawn: Vector3 in SPAWNS:
		var soldier: EnemyController = soldier_scene.instantiate() as EnemyController
		arena.add_child(soldier)
		soldier.global_position = spawn
		soldier.rotation.y = PI  # face the player
		squad.append(soldier)
	await _wait(0.4)

	# --- All three engage.
	var engaged: bool = await _poll(5.0, func() -> bool:
		for soldier: EnemyController in squad:
			var state: StringName = _state(soldier)
			if state != &"Chase" and state != &"CombatPosition" and state != &"Attack":
				return false
		return true)
	_check(engaged, "all three soldiers engage the player")

	# --- Sample the brawl.
	var max_simultaneous_attackers: int = 0
	var attacker_ids: Dictionary = {}
	var secondary_used: bool = false
	var stillness_streak: Dictionary = {}
	var max_stillness: Dictionary = {}
	for soldier: EnemyController in squad:
		stillness_streak[soldier.get_instance_id()] = 0.0
		max_stillness[soldier.get_instance_id()] = 0.0
	var elapsed: float = 0.0
	var heal_timer: float = 0.0
	while elapsed < WINDOW_SECONDS:
		await _wait(SAMPLE_STEP)
		elapsed += SAMPLE_STEP
		heal_timer += SAMPLE_STEP
		if heal_timer >= 2.0:
			heal_timer = 0.0
			player.health.restore_full()
		var attacking_now: int = 0
		for soldier: EnemyController in squad:
			if not is_instance_valid(soldier):
				continue
			var id: int = soldier.get_instance_id()
			var state: StringName = _state(soldier)
			if state == &"Attack":
				attacking_now += 1
				attacker_ids[id] = true
			if state == &"CombatPosition":
				var speed: float = Vector2(soldier.velocity.x, soldier.velocity.z).length()
				if speed < 0.2:
					stillness_streak[id] = float(stillness_streak[id]) + SAMPLE_STEP
					max_stillness[id] = maxf(float(max_stillness[id]), float(stillness_streak[id]))
				else:
					stillness_streak[id] = 0.0
			else:
				stillness_streak[id] = 0.0
		max_simultaneous_attackers = maxi(max_simultaneous_attackers, attacking_now)
		if coordinator.secondary_holder() != null:
			secondary_used = true

	_check(max_simultaneous_attackers <= 1, "never two committed attackers at once (max %d)" % max_simultaneous_attackers)
	_check(max_simultaneous_attackers == 1, "someone actually attacked during the window")
	_check(attacker_ids.size() >= 2, "the commit token rotated between fighters (%d attackers)" % attacker_ids.size())
	_check(secondary_used, "the secondary pressure slot was used")
	var worst_stillness: float = 0.0
	for id: int in max_stillness:
		worst_stillness = maxf(worst_stillness, float(max_stillness[id]))
	_check(worst_stillness < 3.0, "waiting enemies keep moving (worst stillness %.1fs)" % worst_stillness)

	for soldier: EnemyController in squad:
		if is_instance_valid(soldier):
			soldier.queue_free()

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

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
