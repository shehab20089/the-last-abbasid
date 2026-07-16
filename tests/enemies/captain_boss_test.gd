extends Node
## Automated test for the M6 Captain boss actor (GDD §13): a strong guard
## that turns frontal hits into guard damage until heavy pressure breaks it
## (the earned opening), two combo families with a gap closer and a slow
## non-parryable breaker, parryable openers, and a phase-two escalation
## below half health — faster decisions, a third-hit finisher, no health
## restore, no transformation. The arena/gate integration is its own slice.

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"
const BOSS_SCENE_PATH: String = "res://scenes/enemies/captain/captain_boss.tscn"
const BOSS_SPAWN: Vector3 = Vector3(-14, 0.05, 3)

var _failures: int = 0
var _player: PlayerController = null

func _ready() -> void:
	Engine.max_fps = 60
	var arena_scene: PackedScene = load(ARENA_SCENE_PATH)
	var arena: Node = arena_scene.instantiate()
	add_child(arena)
	_run.call_deferred(arena)

func _run(arena: Node) -> void:
	await _test_sequence(arena)
	print("Captain boss test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	_player = arena.get_node_or_null("Player") as PlayerController
	if _player == null:
		_check(false, "player found in arena")
		return

	await _wait(0.8)
	var boss: CaptainController = (load(BOSS_SCENE_PATH) as PackedScene).instantiate() as CaptainController
	arena.add_child(boss)
	boss.global_position = BOSS_SPAWN
	boss.rotation.y = PI  # face south, toward the test positions
	await _wait(0.4)
	_check(boss.profile.display_name == "The Captain" and boss.current_phase == 1,
			"captain spawned in phase one")
	_check(boss.profile.punishes_healing and boss.profile.guard_stamina > 0.0,
			"profile carries heal punish and a guard meter")
	var decision_before: float = boss.profile.decision_cooldown

	# --- §13.2 arsenal probes (deterministic, before any live fighting).
	var set_a: AttackSet = boss.profile.attack_set
	var set_b: AttackSet = boss.profile.attack_set_b
	var breaker: AttackData = set_b.secondary_attack
	_check(not breaker.can_be_parried and breaker.can_be_blocked and breaker.guard_damage >= 50.0,
			"the breaker is blockable but not parryable, with heavy guard damage")
	_check(breaker.startup_time >= 0.9, "the breaker telegraphs slowly (readable tell)")
	var far_distance: float = boss.profile.gap_close_range + 1.0
	_check(boss.choose_attack(far_distance) == boss.profile.gap_closer_attack,
			"beyond gap-close range the captain opens with the gap closer")
	var near_attack: AttackData = boss.choose_attack(1.8)
	_check(near_attack == set_a.get_primary() or near_attack == set_b.get_primary(),
			"in range the captain opens from one of the two families")
	boss.profile.combo_chance = 1.0  # deterministic chain probes
	_check(boss.next_combo_attack(set_a.get_primary(), 1) == set_a.secondary_attack,
			"family A chains the slash into the follow-up")
	_check(boss.next_combo_attack(boss.profile.gap_closer_attack, 1) == set_a.secondary_attack,
			"the gap closer continues into family A")
	_check(boss.next_combo_attack(set_b.get_primary(), 1) == breaker,
			"family B chains the cleave into the breaker")
	_check(boss.next_combo_attack(set_a.secondary_attack, 2) == null,
			"phase-one commits stop at two hits")

	# --- §13.2 strong guard (attacks disabled so he only holds position).
	boss.profile.attack_set = null
	boss.profile.attack_set_b = null
	boss.profile.gap_closer_attack = null
	# 1.9 sits inside the ring tolerance band, so the captain holds ground
	# instead of backpedaling out of the player's reach.
	_player.global_position = BOSS_SPAWN + Vector3(0, 0, 1.9)
	_player.rotation.y = 0.0
	var guarding: bool = await _poll(5.0, func() -> bool:
		return _state(boss) == &"CombatPosition" and boss.defense.is_blocking())
	_check(guarding, "captain holds his guard while positioning")

	var blocked: bool = false
	for _attempt: int in range(6):
		_player.health.restore_full()
		_player.stamina.restore_full()
		var idle_ok: bool = await _poll(2.0, func() -> bool:
			return _player.state_machine.get_current_state_name() == &"Idle")
		if not idle_ok or not boss.defense.is_blocking():
			continue
		_player.global_position = boss.global_position + Vector3(0, 0, 1.9)
		_player.rotation.y = 0.0
		var hp_before: float = boss.health.current_health
		var guard_before: float = boss.stamina.current_stamina
		_tap(&"attack_light")
		var reacted: bool = await _poll(1.0, func() -> bool:
			return boss.stamina.current_stamina < guard_before \
					or boss.health.current_health < hp_before)
		if not reacted:
			continue
		blocked = boss.health.current_health >= hp_before \
				and boss.stamina.current_stamina < guard_before
		if blocked:
			break
	_check(blocked, "frontal hit is blocked: guard stamina pays, health does not")

	# --- Guard break under heavy pressure -> the earned opening lets damage in.
	var broke: bool = false
	var opening: bool = false
	for _cycle: int in range(3):
		broke = false
		for _attempt: int in range(8):
			if _state(boss) == &"Stagger":
				broke = true
				break
			_player.health.restore_full()
			_player.stamina.restore_full()
			var idle_ok: bool = await _poll(2.0, func() -> bool:
				return _player.state_machine.get_current_state_name() == &"Idle")
			if not idle_ok:
				continue
			_player.global_position = boss.global_position + Vector3(0, 0, 1.9)
			_player.rotation.y = 0.0
			_tap(&"attack_heavy")
			var staggered: bool = await _poll(1.4, func() -> bool:
				return _state(boss) == &"Stagger")
			if staggered:
				broke = true
				break
		if not broke:
			break
		# The break stagger is the opening: wait out the player's own attack
		# recovery (a light tap mid-heavy is rightly ignored), then strike.
		var recovered: bool = await _poll(1.5, func() -> bool:
			return _player.state_machine.get_current_state_name() == &"Idle")
		if recovered and _state(boss) == &"Stagger":
			var hp_before: float = boss.health.current_health
			_player.stamina.restore_full()
			_player.global_position = boss.global_position + Vector3(0, 0, 1.5)
			_player.rotation.y = 0.0
			_tap(&"attack_light")
			opening = await _poll(1.2, func() -> bool:
				return boss.health.current_health < hp_before)
		if opening:
			break
		await _wait(2.5)  # let the stagger and guard regen settle, then retry
	_check(broke, "heavy pressure breaks the captain's guard")
	_check(opening, "the guard-break window lets damage through (earned opening)")

	# --- Parryable opener (§13.2 clear parryable vs non-parryable).
	boss.profile.attack_set = set_a  # family A only: opener is the slash
	await _wait(1.0)
	var parried: bool = false
	for _attempt: int in range(6):
		_player.health.restore_full()
		_player.stamina.restore_full()
		var ready_ok: bool = await _poll(2.5, func() -> bool:
			return _player.state_machine.get_current_state_name() == &"Idle")
		if not ready_ok or boss.health.is_dead:
			break
		_player.global_position = boss.global_position + Vector3(0, 0, 1.8)
		_player.rotation.y = 0.0
		var attacking: bool = await _poll(5.0, func() -> bool:
			return _state(boss) == &"Attack")
		if not attacking:
			continue
		await _wait(0.38)
		_tap_press(&"block_parry")
		var interrupted: bool = await _poll(0.8, func() -> bool:
			return _state(boss) == &"Stagger")
		_tap_release(&"block_parry")
		if interrupted:
			parried = true
			break
	_check(parried, "the captain's opener can be parried")

	# --- §13.3 phase two: escalation, no restore, the new finisher.
	boss.profile.attack_set_b = set_b
	boss.profile.gap_closer_attack = load("res://data/attacks/captain_advance.tres") as AttackData
	_check(boss.current_phase == 1, "captain is still phase one before the threshold")
	boss.health.restore_full()
	var target_health: float = boss.health.max_health * 0.45
	boss.health.take_damage(boss.health.max_health * 0.55)
	await _wait(0.1)
	_check(boss.current_phase == 2, "captain enters phase two below half health")
	_check(boss.profile.decision_cooldown < decision_before, "phase two decides faster")
	_check(absf(boss.health.current_health - target_health) < 1.0,
			"no health restore on the phase flip")
	_check(boss.next_combo_attack(set_a.secondary_attack, 2) == boss.profile.phase_two_finisher,
			"phase two introduces the overhead finisher as a third hit")
	_check(boss.next_combo_attack(boss.profile.phase_two_finisher, 3) == null,
			"phase-two commits stop at three hits")

	# --- Death cleanup.
	boss.health.take_damage(9999.0)
	var died: bool = await _poll(1.5, func() -> bool:
		return _state(boss) == &"Dead")
	_check(died, "captain dies and the fight ends")
	if is_instance_valid(boss):
		boss.queue_free()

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

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
