extends Node
## Automated test for the HealthComponent / StaminaComponent contracts
## (GDD §22.6) and the stamina edge cases from §25.1/§25.2:
## duplicate death, clamping, rejected spends, never-negative stamina,
## regen delay and rate, single depleted/recovered emissions.
## Prints PASS/FAIL lines and quits (exit code 1 on any failure).

var _failures: int = 0

var _health_changed_count: int = 0
var _damaged_count: int = 0
var _died_count: int = 0
var _stamina_changed_count: int = 0
var _depleted_count: int = 0
var _recovered_count: int = 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	await _test_health()
	await _test_stamina()
	print("Component smoke test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_health() -> void:
	var health: HealthComponent = HealthComponent.new()
	health.max_health = 100.0
	add_child(health)
	health.health_changed.connect(func(_current: float, _maximum: float) -> void: _health_changed_count += 1)
	health.damaged.connect(func(_result: DamageResult) -> void: _damaged_count += 1)
	health.died.connect(func(_context: DamageContext) -> void: _died_count += 1)

	_check(health.current_health == 100.0, "health starts at max")
	_check(health.take_damage(0.0) == null, "non-positive damage rejected")
	_check(_damaged_count == 0, "rejected damage emits nothing")

	var result: DamageResult = health.take_damage(30.0, _make_context(30.0))
	_check(result != null and is_equal_approx(result.health_damage, 30.0), "damage result reports 30 applied")
	_check(is_equal_approx(health.current_health, 70.0), "health 100 -> 70")
	_check(_damaged_count == 1 and _health_changed_count == 1, "damaged + health_changed emitted once")

	health.heal(20.0)
	_check(is_equal_approx(health.current_health, 90.0), "heal 70 -> 90")
	health.heal(500.0)
	_check(is_equal_approx(health.current_health, 100.0), "heal clamps at max")
	var changed_before: int = _health_changed_count
	health.heal(10.0)
	_check(_health_changed_count == changed_before, "heal at full emits nothing")

	var lethal: DamageResult = health.take_damage(150.0, _make_context(150.0))
	_check(lethal != null and lethal.was_lethal, "overkill hit is lethal")
	_check(is_equal_approx(lethal.health_damage, 100.0), "applied damage capped at remaining health")
	_check(health.is_dead and health.current_health == 0.0, "dead at exactly zero health")
	_check(_died_count == 1, "died emitted once")

	_check(health.take_damage(10.0) == null, "damage after death rejected")
	health.heal(10.0)
	_check(health.current_health == 0.0, "heal after death rejected")
	_check(_died_count == 1, "no duplicate death")

	health.restore_full()
	_check(not health.is_dead and health.current_health == 100.0, "restore_full revives to max")
	health.queue_free()

func _test_stamina() -> void:
	var stamina: StaminaComponent = StaminaComponent.new()
	stamina.max_stamina = 100.0
	stamina.regen_rate = 200.0
	stamina.regen_delay = 0.4
	add_child(stamina)
	stamina.stamina_changed.connect(func(_current: float, _maximum: float) -> void: _stamina_changed_count += 1)
	stamina.stamina_depleted.connect(func() -> void: _depleted_count += 1)
	stamina.stamina_recovered.connect(func() -> void: _recovered_count += 1)

	_check(stamina.current_stamina == 100.0, "stamina starts at max")
	_check(not stamina.try_spend(0.0), "non-positive cost rejected")
	_check(stamina.try_spend(30.0), "spend 30 succeeds")
	_check(is_equal_approx(stamina.current_stamina, 70.0), "stamina 100 -> 70")
	_check(not stamina.can_afford(80.0), "cannot afford 80 at 70")
	_check(not stamina.try_spend(80.0), "spend beyond current rejected")
	_check(is_equal_approx(stamina.current_stamina, 70.0), "failed spend leaves stamina untouched")

	_check(is_equal_approx(stamina.drain(200.0), 70.0), "drain returns actually drained amount")
	_check(stamina.current_stamina == 0.0 and stamina.is_depleted, "drained to zero, never negative")
	_check(_depleted_count == 1, "depleted emitted once")
	_check(stamina.drain(10.0) == 0.0, "drain at zero drains nothing")
	_check(_depleted_count == 1, "no duplicate depleted")

	await _wait(0.2)
	_check(stamina.current_stamina == 0.0, "no regen during regen_delay")
	await _wait(1.0)
	_check(stamina.current_stamina == stamina.max_stamina, "regen refills to max")
	_check(_recovered_count == 1, "recovered emitted once at full")
	await _wait(0.3)
	_check(_recovered_count == 1, "recovered not re-emitted while staying full")

	_check(stamina.try_spend(50.0), "spend 50 after refill")
	await _wait(0.2)
	_check(is_equal_approx(stamina.drain(10.0), 10.0), "mid-delay drain applies")
	await _wait(0.25)
	_check(is_equal_approx(stamina.current_stamina, 40.0), "drain resets the regen delay")
	stamina.queue_free()

func _make_context(damage: float) -> DamageContext:
	var context: DamageContext = DamageContext.new()
	context.attack_id = &"test_attack"
	context.damage = damage
	return context

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
