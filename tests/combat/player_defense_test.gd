extends Node
## Automated test for the defense slice (GDD §25.2 combat matrix, §10.5):
## unguarded hits flinch, frontal block negates damage and drains stamina by
## guard damage, a fresh-press parry interrupts with no cost, attacks from
## behind bypass the block, dodge i-frames make the attack miss, guard break
## staggers (and the player cannot act), death respawns at the arena spawn,
## and an attacking dummy actually lands hits end-to-end.
## Player stamina regen is 0 during the test for deterministic numbers.

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"
const DUMMY_SCENE_PATH: String = "res://scenes/characters/training_dummy/training_dummy.tscn"

var _failures: int = 0
var _last_result: DamageResult = null

var _player: PlayerController = null
var _attacker: Node3D = null
var _test_hitbox: Hitbox = null
var _swipe: AttackData = null

func _ready() -> void:
	Engine.max_fps = 60
	var arena_scene: PackedScene = load(ARENA_SCENE_PATH)
	var arena: Node = arena_scene.instantiate()
	add_child(arena)
	_run.call_deferred(arena)

func _run(arena: Node) -> void:
	await _test_sequence(arena)
	print("Player defense test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	_player = arena.get_node_or_null("Player") as PlayerController
	if _player == null:
		_check(false, "player found in arena")
		return
	_player.stamina.regen_rate = 0.0

	_attacker = Node3D.new()
	_attacker.name = "TestAttacker"
	add_child(_attacker)
	_test_hitbox = Hitbox.new()
	_test_hitbox.collision_layer = 64  # EnemyHitbox
	_test_hitbox.collision_mask = 8   # scans PlayerHurtbox
	var shape: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 1.0
	shape.shape = sphere
	shape.position = Vector3(0, 1, 0)
	_test_hitbox.add_child(shape)
	_attacker.add_child(_test_hitbox)
	_test_hitbox.hit_confirmed.connect(func(result: DamageResult, _hb: Hurtbox) -> void:
		_last_result = result
	)

	_swipe = AttackData.new()
	_swipe.attack_id = &"test_swipe"
	_swipe.damage = 15.0
	_swipe.guard_damage = 20.0
	_swipe.hit_stop_seconds = 0.0

	await _wait(0.6)
	_check(_player.state_machine.get_current_state_name() == &"Idle", "starts in Idle")

	# --- (a) Unguarded frontal hit: damage + flinch.
	await _swing()
	_check(is_equal_approx(_player.health.current_health, 85.0), "unguarded hit deals 15 (100 -> 85)")
	_check(_player.state_machine.get_current_state_name() == &"Hit", "hit reaction plays")
	await _wait(0.6)
	_check(_player.state_machine.get_current_state_name() == &"Idle", "recovers from flinch")

	# --- (b) Frontal block: no health loss, guard damage drains stamina.
	_tap_press(&"block_parry")
	await _wait(0.4)
	_check(_player.state_machine.get_current_state_name() == &"Block", "blocking on hold")
	await _swing()
	_check(_last_result != null and _last_result.was_blocked, "frontal hit was blocked")
	_check(is_equal_approx(_player.health.current_health, 85.0), "block negated health damage")
	_check(is_equal_approx(_player.stamina.current_stamina, 80.0), "guard damage drained 20 stamina")
	_check(_player.state_machine.get_current_state_name() == &"Block", "still blocking after impact")
	_tap_release(&"block_parry")
	await _wait(0.2)

	# --- (c) Parry: fresh press window interrupts with no cost.
	_tap_press(&"block_parry")
	await _physics_frames(1)
	await _swing()
	_check(_last_result != null and _last_result.was_parried, "attack inside the window was parried")
	_check(is_equal_approx(_player.health.current_health, 85.0), "parry prevented all damage")
	_check(is_equal_approx(_player.stamina.current_stamina, 80.0), "parry cost no stamina")
	_tap_release(&"block_parry")
	await _wait(0.3)

	# --- (d) Attack from behind bypasses the block (§25.2).
	_tap_press(&"block_parry")
	await _wait(0.4)
	await _swing(true)
	_check(is_equal_approx(_player.health.current_health, 70.0), "rear hit bypassed the block (85 -> 70)")
	_check(_player.state_machine.get_current_state_name() == &"Hit", "rear hit causes a flinch")
	_tap_release(&"block_parry")
	await _wait(0.6)

	# --- (e) Dodge i-frames: the eligible attack misses.
	_check(_player.state_machine.get_current_state_name() == &"Idle", "idle before dodge")
	_tap(&"dodge")
	await _wait(0.15)
	await _swing()
	_check(_last_result != null and _last_result.was_missed, "attack during i-frames misses")
	_check(is_equal_approx(_player.health.current_health, 70.0), "no damage taken while invulnerable")
	_check(is_equal_approx(_player.stamina.current_stamina, 65.0), "dodge cost 15 stamina")
	await _wait(0.5)

	# --- (f) Guard break: blocking on empty stamina staggers.
	_player.stamina.drain(_player.stamina.current_stamina - 15.0)
	_tap_press(&"block_parry")
	await _wait(0.4)
	await _swing()
	_check(_last_result != null and _last_result.caused_guard_break, "guard broke at zero stamina")
	_check(_player.stamina.current_stamina == 0.0, "stamina drained to exactly zero")
	_check(is_equal_approx(_player.health.current_health, 70.0), "breaking hit still dealt no health damage")
	_check(_player.state_machine.get_current_state_name() == &"Stagger", "guard break staggers")
	_tap(&"attack_light")
	await _wait(0.2)
	_check(_player.state_machine.get_current_state_name() == &"Stagger", "cannot act while staggered")
	_tap_release(&"block_parry")
	await _wait(1.7)
	_check(_player.state_machine.get_current_state_name() == &"Idle", "recovers from stagger")

	# --- (g) Death and respawn at the arena spawn.
	_player.stamina.restore_full()
	_player.health.take_damage(69.0)
	await _swing()
	_check(_player.health.is_dead, "lethal hit kills")
	_check(_player.state_machine.get_current_state_name() == &"Dead", "dead state entered")
	_tap(&"attack_light")
	await _wait(0.2)
	_check(_player.state_machine.get_current_state_name() == &"Dead", "cannot act while dead")
	await _wait(2.4)
	_check(_player.state_machine.get_current_state_name() == &"Idle", "respawned to Idle")
	_check(_player.health.current_health == 100.0 and _player.stamina.current_stamina == 100.0,
			"respawn restored health and stamina")
	var spawn_offset: Vector2 = Vector2(_player.global_position.x, _player.global_position.z) - Vector2(0.0, 8.0)
	_check(spawn_offset.length() < 1.0, "respawned at the arena spawn point")

	# --- (h) An attacking dummy lands a hit end-to-end.
	_player.stamina.regen_rate = 0.0
	var dummy_scene: PackedScene = load(DUMMY_SCENE_PATH)
	var dummy: TrainingDummy = dummy_scene.instantiate() as TrainingDummy
	dummy.attacks_enabled = true
	add_child(dummy)
	dummy.global_position = _player.global_position + Vector3(0, 0, -1.6)
	var was_hit: bool = false
	for _i: int in range(10):
		await _wait(0.8)
		if _player.health.current_health < 100.0:
			was_hit = true
			break
	_check(was_hit, "attacking dummy hits an undefended player")
	dummy.queue_free()

func _swing(from_behind: bool = false) -> void:
	var offset: Vector3 = Vector3(0, 0, 1.2) if from_behind else Vector3(0, 0, -1.2)
	_attacker.global_position = _player.global_position + offset
	_test_hitbox.begin_attack(_swipe, _attacker)
	await _physics_frames(3)
	_test_hitbox.end_attack()
	await _physics_frames(3)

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

func _physics_frames(count: int) -> void:
	for _i: int in range(count):
		await get_tree().physics_frame

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
