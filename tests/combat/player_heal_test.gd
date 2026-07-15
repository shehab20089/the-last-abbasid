extends Node
## Automated test for the healing item (GDD §9.4, §25.2): charges are
## limited and exported, healing is interruptible (charge spent, heal lost),
## refused at full health or with no charges, checkpoints and respawns
## refill charges, and healing never applies after death.

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"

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
	print("Player heal test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	_player = arena.get_node_or_null("Player") as PlayerController
	var checkpoint: Checkpoint = arena.get_node_or_null("Checkpoint") as Checkpoint
	if _player == null or checkpoint == null:
		_check(false, "player and checkpoint found in arena")
		return
	_player.stamina.regen_rate = 0.0

	await _wait(0.6)
	_check(_player.healing.current_charges == 3, "starts with 3 charges")

	# --- Refused at full health.
	_tap(&"heal")
	await _wait(0.2)
	_check(_player.state_machine.get_current_state_name() == &"Idle", "heal refused at full health")
	_check(_player.healing.current_charges == 3, "no charge spent when refused")

	# --- Successful heal: charge on start, health at the apply point.
	_player.health.take_damage(50.0)
	_tap(&"heal")
	await _wait(0.15)
	_check(_player.state_machine.get_current_state_name() == &"Heal", "heal state entered")
	_check(_player.healing.current_charges == 2, "charge consumed on start")
	await _wait(0.35)
	_check(is_equal_approx(_player.health.current_health, 50.0), "heal not yet applied mid-drink")
	await _wait(0.55)
	_check(is_equal_approx(_player.health.current_health, 90.0), "heal applied 40 at the apply point")
	await _wait(0.35)
	_check(_player.state_machine.get_current_state_name() == &"Idle", "heal finishes back to Idle")

	# --- Interrupted heal: charge lost, heal never lands.
	_player.health.take_damage(50.0)
	_tap(&"heal")
	await _wait(0.3)
	_hit_player(10.0)
	await _wait(0.1)
	_check(_player.state_machine.get_current_state_name() == &"Hit", "hit interrupts the heal")
	_check(_player.healing.current_charges == 1, "interrupted heal still spent the charge")
	await _wait(0.9)
	_check(is_equal_approx(_player.health.current_health, 30.0), "interrupted heal never applied")

	# --- Last charge, then refusal when empty.
	_tap(&"heal")
	await _wait(1.3)
	_check(is_equal_approx(_player.health.current_health, 70.0), "last charge heals (30 -> 70)")
	_check(_player.healing.current_charges == 0, "charges exhausted")
	_tap(&"heal")
	await _wait(0.2)
	_check(_player.state_machine.get_current_state_name() == &"Idle", "heal refused with no charges")

	# --- Checkpoint rest refills charges.
	_player.global_position = checkpoint.global_position + Vector3(0, 0, 0.6)
	await _wait(0.25)
	_tap(&"interact")
	await _wait(0.4)
	_check(_player.healing.current_charges == 3, "checkpoint rest refills charges")
	_check(_player.health.current_health == 100.0, "checkpoint rest refills health")

	# --- Death during heal: healing does not apply after death (§25.2).
	_player.health.take_damage(85.0)
	_tap(&"heal")
	await _wait(0.3)
	_hit_player(999.0)
	await _wait(0.1)
	_check(_player.health.is_dead and _player.health.current_health == 0.0, "player died mid-heal")
	_check(_player.state_machine.get_current_state_name() == &"Dead", "dead state entered mid-heal")
	await _wait(0.8)
	_check(_player.health.is_dead and _player.health.current_health == 0.0,
			"healing did not apply after death")
	await _wait(2.0)
	_check(not _player.health.is_dead and _player.healing.current_charges == 3,
			"respawn restored charges")

func _hit_player(damage: float) -> void:
	var context: DamageContext = DamageContext.new()
	context.attack_id = &"test_hit"
	context.damage = damage
	_player.receiver.receive_hit(context)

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
