extends Node3D
## Automated test for the hitbox -> hurtbox -> DamageReceiver -> Health
## pipeline (GDD §10.4, §25.2 combat matrix). Builds a defender and an
## attacker in code, then verifies: disabled-by-default, one hit per swing,
## re-hit on a new swing, out-of-range miss, entering during the active
## window, lethal resolution, and dead targets producing no confirmed hits.
## Prints PASS/FAIL and quits (exit code 1 on any failure).
## NOTE: one "refusing to arm" ERROR line is expected — it is under test.

var _failures: int = 0
var _hit_confirmed_count: int = 0
var _hit_received_count: int = 0
var _died_count: int = 0
var _last_result: DamageResult = null

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	await _test_pipeline()
	print("Hitbox pipeline test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_pipeline() -> void:
	# --- Defender: Health + DamageReceiver + Hurtbox (sphere r=0.5) at origin.
	var defender: Node3D = Node3D.new()
	defender.name = "Defender"
	add_child(defender)

	var health: HealthComponent = HealthComponent.new()
	health.name = "Health"
	health.max_health = 100.0
	defender.add_child(health)

	var receiver: DamageReceiver = DamageReceiver.new()
	receiver.name = "Receiver"
	receiver.health_path = NodePath("../Health")
	defender.add_child(receiver)

	var hurtbox: Hurtbox = Hurtbox.new()
	hurtbox.name = "Hurtbox"
	hurtbox.receiver_path = NodePath("../Receiver")
	hurtbox.collision_layer = 16  # Layer 5: EnemyHurtbox
	hurtbox.collision_mask = 0
	var hurt_shape: CollisionShape3D = CollisionShape3D.new()
	var hurt_sphere: SphereShape3D = SphereShape3D.new()
	hurt_sphere.radius = 0.5
	hurt_shape.shape = hurt_sphere
	hurtbox.add_child(hurt_shape)
	defender.add_child(hurtbox)

	# --- Attacker: Hitbox (sphere r=0.8), overlapping the defender.
	var attacker: Node3D = Node3D.new()
	attacker.name = "Attacker"
	add_child(attacker)
	attacker.position = Vector3(0, 0, -1)

	var hitbox: Hitbox = Hitbox.new()
	hitbox.name = "Hitbox"
	hitbox.collision_layer = 32  # Layer 6: PlayerHitbox
	hitbox.collision_mask = 16   # scans EnemyHurtbox only
	var hit_shape: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.8
	hit_shape.shape = hit_sphere
	hitbox.add_child(hit_shape)
	attacker.add_child(hitbox)

	health.died.connect(func(_context: DamageContext) -> void: _died_count += 1)
	receiver.hit_received.connect(func(_result: DamageResult) -> void: _hit_received_count += 1)
	hitbox.hit_confirmed.connect(func(result: DamageResult, _hb: Hurtbox) -> void:
		_hit_confirmed_count += 1
		_last_result = result
	)

	var light: AttackData = AttackData.new()
	light.attack_id = &"test_light"
	light.damage = 25.0

	await _physics_settle()
	_check(_hit_confirmed_count == 0 and health.current_health == 100.0,
			"disabled hitbox does not hit while overlapping")

	hitbox.begin_attack(light, attacker)
	await _physics_settle()
	_check(_hit_confirmed_count == 1, "one hit confirmed when armed over an overlap")
	_check(is_equal_approx(health.current_health, 75.0), "health 100 -> 75")
	_check(_hit_received_count == 1, "receiver emitted hit_received once")
	_check(_last_result != null and is_equal_approx(_last_result.health_damage, 25.0),
			"result carries applied damage")
	_check(_last_result != null and _last_result.context.attack_id == &"test_light",
			"context carries the attack id")
	_check(_last_result != null and _last_result.context.direction.is_equal_approx(Vector3(0, 0, 1)),
			"direction points attacker -> defender")

	await _physics_settle()
	await _physics_settle()
	_check(_hit_confirmed_count == 1 and is_equal_approx(health.current_health, 75.0),
			"no duplicate hit within one swing")

	hitbox.end_attack()
	_check(not hitbox.is_active, "hitbox disabled after end_attack")
	hitbox.begin_attack(light, attacker)
	await _physics_settle()
	_check(_hit_confirmed_count == 2 and is_equal_approx(health.current_health, 50.0),
			"a new swing hits the same target once more")

	hitbox.end_attack()
	attacker.position = Vector3(0, 0, -10)
	await _physics_settle()
	hitbox.begin_attack(light, attacker)
	await _physics_settle()
	_check(_hit_confirmed_count == 2, "out-of-range swing hits nothing")

	attacker.position = Vector3(0, 0, -1)
	await _physics_settle()
	_check(_hit_confirmed_count == 3 and is_equal_approx(health.current_health, 25.0),
			"target entering during the active window is hit")
	hitbox.end_attack()

	var heavy: AttackData = AttackData.new()
	heavy.attack_id = &"test_heavy"
	heavy.damage = 999.0
	hitbox.begin_attack(heavy, attacker)
	await _physics_settle()
	_check(health.is_dead and _died_count == 1, "lethal swing kills exactly once")
	_check(_hit_confirmed_count == 4, "lethal hit was confirmed")
	hitbox.end_attack()

	hitbox.begin_attack(light, attacker)
	await _physics_settle()
	_check(_hit_confirmed_count == 4, "dead target produces no confirmed hits")
	hitbox.end_attack()

	hitbox.begin_attack(null, attacker)
	_check(not hitbox.is_active, "null attack refuses to arm (expected ERROR above)")

func _physics_settle() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
