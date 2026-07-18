extends Node
## Automated end-to-end test for the player combat slice (GDD §25.2):
## whiffs cost stamina, hits damage the dummy, the light combo queues during
## active/recovery only (mash during startup is ignored, §10.1), insufficient
## stamina blocks the action, heavy lands harder, a locked target dying
## releases lock-on (§8.1), dummies respawn, and sprinting drains stamina.
## Input goes through the real input pipeline via InputEventAction.
## Player stamina regen is set to 0 during the test for deterministic math.

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"

var _failures: int = 0

func _ready() -> void:
	Engine.max_fps = 60
	var arena_scene: PackedScene = load(ARENA_SCENE_PATH)
	var arena: Node = arena_scene.instantiate()
	add_child(arena)
	_run.call_deferred(arena)

func _run(arena: Node) -> void:
	await _test_sequence(arena)
	print("Player attack test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	var player: PlayerController = arena.get_node_or_null("Player") as PlayerController
	var dummy: TrainingDummy = arena.get_node_or_null("DummyA") as TrainingDummy
	if player == null or dummy == null:
		_check(false, "player and dummy found in arena")
		return
	player.stamina.regen_rate = 0.0

	await _wait(0.6)
	_check(player.state_machine.get_current_state_name() == &"Idle", "starts in Idle")
	_check(player.stamina.current_stamina == 100.0, "stamina starts full")

	# --- Whiff: far from any dummy; costs stamina, damages nothing (§10.2).
	_tap(&"attack_light")
	await _wait(0.15)
	_check(player.state_machine.get_current_state_name() == &"Attack", "attack state entered")
	_check(is_equal_approx(player.stamina.current_stamina, 90.0), "whiff spent stamina on entry")
	await _wait(0.9)
	_check(player.state_machine.get_current_state_name() == &"Idle", "attack recovers to Idle")
	_check(dummy.health.current_health == 80.0, "whiff damaged nothing")

	# --- Single hit: teleport next to DummyA, facing it (-Z).
	player.global_position = dummy.global_position + Vector3(0, 0.05, 1.4)
	player.rotation.y = 0.0
	await _wait(0.2)
	_tap(&"attack_light")
	await _wait(0.6)
	_check(is_equal_approx(dummy.health.current_health, 68.0), "light hit deals 12 (80 -> 68)")
	await _wait(0.6)
	_check(player.state_machine.get_current_state_name() == &"Idle", "back to Idle after hit")
	_check(is_equal_approx(player.stamina.current_stamina, 80.0), "stamina 90 -> 80")

	# --- Combo: queue the second light during active/recovery.
	_tap(&"attack_light")
	await _wait(0.3)
	_tap(&"attack_light")
	await _wait(0.45)
	_check(is_equal_approx(dummy.health.current_health, 56.0), "combo hit 1 landed (68 -> 56)")
	await _wait(0.6)
	_check(is_equal_approx(dummy.health.current_health, 41.0), "combo hit 2 landed (56 -> 41)")
	_check(is_equal_approx(player.stamina.current_stamina, 58.0), "combo spent 10 + 12 stamina")
	await _wait(0.65)
	_check(player.state_machine.get_current_state_name() == &"Idle", "combo ends in Idle")

	# --- Mash during startup must NOT queue a chain (§10.1).
	_tap(&"attack_light")
	await _wait(0.1)
	_tap(&"attack_light")
	await _wait(1.0)
	_check(player.state_machine.get_current_state_name() == &"Idle", "mash during startup does not chain")
	_check(is_equal_approx(dummy.health.current_health, 29.0), "mash swing still hit once (41 -> 29)")
	_check(is_equal_approx(player.stamina.current_stamina, 48.0), "only one swing was paid for")

	# --- Insufficient stamina: action must not begin (§9.3, §25.2).
	player.stamina.drain(player.stamina.current_stamina - 5.0)
	_tap(&"attack_light")
	await _wait(0.2)
	_check(player.state_machine.get_current_state_name() == &"Idle", "attack refused without stamina")
	_check(is_equal_approx(player.stamina.current_stamina, 5.0), "refused attack spent nothing")

	# --- Heavy attack.
	player.stamina.restore_full()
	_tap(&"attack_heavy")
	await _wait(0.85)
	_check(is_equal_approx(dummy.health.current_health, 1.0), "heavy deals 28 (29 -> 1)")
	await _wait(0.75)
	_check(player.state_machine.get_current_state_name() == &"Idle", "heavy recovers to Idle")
	_check(is_equal_approx(player.stamina.current_stamina, 78.0), "heavy spent 22 stamina")

	# --- Kill while locked on: lock must release (§8.1, §25.2).
	_tap(&"lock_on")
	await _wait(0.1)
	_check(player.targeting.is_locked() and player.targeting.current_target == dummy, "locked onto DummyA")
	_tap(&"attack_light")
	await _wait(0.9)
	_check(dummy.health.is_dead, "dummy died")
	_check(not player.targeting.is_locked(), "lock released when target died")
	_check(not dummy.is_in_group(&"lock_on_targets"), "dead dummy left the lock-on group")

	# --- Respawn.
	await _wait(2.8)
	_check(not dummy.health.is_dead and dummy.health.current_health == 80.0, "dummy respawned at full health")
	_check(dummy.is_in_group(&"lock_on_targets"), "respawned dummy is lockable again")

	# --- Full three-link light chain (§10.2 "two or three attacks"): every
	# link queues inside the previous link's window and lands its own damage.
	player.stamina.restore_full()
	player.global_position = dummy.global_position + Vector3(0, 0.05, 1.4)
	player.rotation.y = 0.0
	await _wait(0.3)
	_tap(&"attack_light")          # link 1 runs 0.00 -> 0.75
	await _wait(0.3)
	_tap(&"attack_light")          # queued in link 1's active frames
	await _wait(0.75)
	_tap(&"attack_light")          # queued in link 2's active frames
	await _wait(1.9)
	_check(is_equal_approx(dummy.health.current_health, 35.0),
			"three-link light chain dealt 12+15+18 (80 -> 35)")
	_check(is_equal_approx(player.stamina.current_stamina, 63.0),
			"three-link chain spent 10+12+15 stamina")
	_check(player.state_machine.get_current_state_name() == &"Idle", "three-link chain ends in Idle")

	# --- Heavy chain window: a heavy demands commitment, so a press during
	# its swing is ignored (chain_queue_recovery_only, §10.1).
	player.stamina.restore_full()
	_tap(&"attack_heavy")
	await _wait(0.5)               # still inside startup/active
	_tap(&"attack_heavy")
	await _wait(1.6)
	_check(is_equal_approx(player.stamina.current_stamina, 78.0),
			"heavy press during the swing does not chain (only 22 spent)")

	# --- Queued properly inside recovery, the heavy follow-up runs. It costs
	# MORE stamina for LESS damage than the opener, so chaining heavies is a
	# damage-per-stamina loss rather than a mashing reward (§10.1, §10.2).
	player.stamina.restore_full()
	_tap(&"attack_heavy")
	await _wait(0.75)              # 0.45 startup + 0.20 active -> recovery
	_tap(&"attack_heavy")
	await _wait(2.3)
	_check(is_equal_approx(player.stamina.current_stamina, 52.0),
			"heavy chain spent 22 + 26 stamina")
	_check(player.state_machine.get_current_state_name() == &"Idle", "heavy chain ends in Idle")

	# --- Sprint drains stamina (§9.3).
	player.stamina.restore_full()
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _wait(0.6)
	_check(player.state_machine.get_current_state_name() == &"Sprint", "sprinting")
	var sprint_stamina: float = player.stamina.current_stamina
	_check(sprint_stamina < 98.0 and sprint_stamina > 90.0, "sprint drained stamina (%.1f)" % sprint_stamina)
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await _wait(0.5)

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
