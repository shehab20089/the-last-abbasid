extends Node
## Automated test for the M5 narrative pass (GDD §6.4 beats in the
## district): the chapter intro runs once on a new game, NPC talks set
## their story flags and re-aim the objective, area triggers fire once,
## manuscript fragments collect into the reserved save field and stay
## collected, and the sealed gate hints while the elite lives then plays
## the chapter ending back to the title once it falls.

const DISTRICT_NAME: String = "District"
const WOUNDED_STAND: Vector3 = Vector3(42, 0.05, 22.6)
const SCHOLAR_STAND: Vector3 = Vector3(-12, 0.05, 16)
const ARCHIVE_ZONE: Vector3 = Vector3(6, 0.05, -6.5)
const FRAGMENT_STAND: Vector3 = Vector3(-17, 3.08, 3.9)
const GATE_STAND: Vector3 = Vector3(-2, 0.05, -28.8)

var _failures: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _run() -> void:
	await _test_sequence()
	SaveManager.delete_save()
	print("Narrative flow test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence() -> void:
	SaveManager.delete_save()
	GameSession.start_new_game()
	await _wait(1.6)
	var level: Node = get_tree().current_scene
	_check(level != null and level.name == DISTRICT_NAME, "new game enters the district")
	_check(GameSession.get_world_flag(&"chapter_intro_seen"), "chapter intro played on a fresh start")
	var player: PlayerController = get_tree().get_first_node_in_group(&"player") as PlayerController
	if player == null:
		_check(false, "player present")
		return
	var hud: CanvasLayer = get_tree().get_first_node_in_group(&"narrative_ui") as CanvasLayer
	_check(hud != null, "narrative HUD surface present")

	# --- Beat 1: the wounded soldier at the guard post.
	var talked: bool = await _talk(player, WOUNDED_STAND, &"met_wounded_soldier")
	_check(talked, "wounded soldier talk sets its story flag")
	var subtitle: Label = hud.get_node("%SubtitleLabel") as Label if hud != null else null
	_check(subtitle != null and subtitle.visible and subtitle.text.begins_with("Wounded Soldier:"),
			"subtitle lines show with the speaker name")

	# --- Beat 3: the scholar re-aims the objective at the archive.
	talked = await _talk(player, SCHOLAR_STAND, &"scholar_warned")
	_check(talked, "scholar talk sets the story flag")
	var objective: Label = hud.get_node("%ObjectiveLabel") as Label if hud != null else null
	_check(objective != null and objective.visible and objective.text.contains("archive"),
			"scholar changes the objective to the archive")

	# --- Area trigger: the archive discovery fires once on entry.
	player.global_position = ARCHIVE_ZONE
	var triggered: bool = await _poll(2.0, func() -> bool:
		return GameSession.get_world_flag(&"archive_reached"))
	_check(triggered, "entering the archive fires its narrative trigger")

	# --- Collectible: the rooftop fragment collects and saves immediately.
	var collected: bool = false
	for _attempt: int in range(6):
		player.health.restore_full()
		player.stamina.restore_full()
		player.global_position = FRAGMENT_STAND
		var idle_ok: bool = await _poll(2.5, func() -> bool:
			return player.state_machine.get_current_state_name() == &"Idle")
		if idle_ok:
			_tap(&"interact")
		collected = await _poll(1.2, func() -> bool:
			return GameSession.is_collected(&"fragment_rooftop_watch"))
		if collected:
			break
	_check(collected, "manuscript fragment collected")
	var save_data: Dictionary = SaveManager.load_game()
	var saved_list: Variant = save_data.get("collectibles", [])
	_check(saved_list is Array and (saved_list as Array).has("fragment_rooftop_watch"),
			"collectible recorded in the reserved save field")
	var fragment: Area3D = level.get_node_or_null("FragmentRooftop") as Area3D
	_check(fragment != null and not fragment.visible, "collected fragment leaves the world")

	# --- The sealed gate: hint only while the elite lives (Beat 5).
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var gate_ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			Vector3(-2, 1.5, -29), Vector3(-2, 1.5, -33), 1)
	player.global_position = GATE_STAND
	await _wait(0.3)
	_tap(&"interact")
	await _wait(0.5)
	_check(get_tree().current_scene != null and get_tree().current_scene.name == DISTRICT_NAME \
			and not GameSession.get_world_flag(&"captain_gate_open"),
			"gate only hints while the elite lives")
	_check(not space.intersect_ray(gate_ray).is_empty(), "the seal physically blocks the arena")

	# --- Fell the elite; examining now unseals the gate.
	var elite: EnemyController = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: EnemyController = node as EnemyController
		if enemy != null and enemy.profile.punishes_healing \
				and enemy.profile.phase_two_threshold <= 0.0:
			elite = enemy
			break
	_check(elite != null, "elite located at the gate")
	if elite != null:
		elite.health.take_damage(999.0)
	await _wait(0.6)
	var opened_gate: bool = false
	for _attempt: int in range(5):
		player.health.restore_full()
		player.stamina.restore_full()
		player.global_position = GATE_STAND
		var idle_ok: bool = await _poll(2.0, func() -> bool:
			return player.state_machine.get_current_state_name() == &"Idle")
		if idle_ok:
			_tap(&"interact")
		opened_gate = await _poll(2.0, func() -> bool:
			return GameSession.get_world_flag(&"captain_gate_open"))
		if opened_gate:
			break
	_check(opened_gate, "examining after the elite falls unseals the gate")
	await _wait(1.8)  # slab sink, deferred collision clear, navmesh rebake
	_check(space.intersect_ray(gate_ray).is_empty(), "the opened gate clears the way in")

	# --- The arena: boss bar on entry, Beat 6 ending on the Captain's death.
	player.global_position = Vector3(-2, 0.05, -32.7)
	await _wait(0.4)
	var boss: CaptainController = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var candidate: CaptainController = node as CaptainController
		if candidate != null:
			boss = candidate
			break
	_check(boss != null, "the Captain waits in the arena")
	var boss_box: Control = hud.get_node("%BossBox") as Control if hud != null else null
	_check(boss_box != null and boss_box.visible, "boss health bar raises on arena entry")
	if boss != null:
		boss.health.take_damage(9999.0)
	var defeated: bool = await _poll(2.0, func() -> bool:
		return GameSession.get_world_flag(&"captain_defeated"))
	_check(defeated, "the Captain's defeat is recorded")
	_check(boss_box != null and not boss_box.visible, "boss bar clears on the Captain's death")
	var on_title: bool = await _poll(14.0, func() -> bool:
		return get_tree().current_scene != null and get_tree().current_scene.name == "TitleScreen")
	_check(on_title, "the chapter ending returns to the title (Beat 6)")
	var reloaded: Dictionary = SaveManager.load_game()
	var flags: Variant = reloaded.get("world_flags", {})
	_check(flags is Dictionary and bool((flags as Dictionary).get("captain_defeated", false)) \
			and bool((flags as Dictionary).get("captain_gate_open", false)),
			"gate and defeat flags persisted to the save")

func _talk(player: PlayerController, stand: Vector3, flag: StringName) -> bool:
	for _attempt: int in range(6):
		player.health.restore_full()
		player.stamina.restore_full()
		player.global_position = stand
		var idle_ok: bool = await _poll(2.5, func() -> bool:
			return player.state_machine.get_current_state_name() == &"Idle")
		if idle_ok:
			_tap(&"interact")
		var done: bool = await _poll(1.2, func() -> bool:
			return GameSession.get_world_flag(flag))
		if done:
			return true
	return GameSession.get_world_flag(flag)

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
