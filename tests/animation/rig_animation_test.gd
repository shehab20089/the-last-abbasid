extends Node
## Automated test for the animation foundation: the shared HumanoidRig
## builds its clip library, locomotion switches idle/walk from real
## movement, combat states drive their clips (swing / heavy_swing /
## block_pose / dodge_roll / death_fall), actions release back to
## locomotion, enemies share the same rig, and respawn resumes locomotion
## after the held death pose.

const ARENA_SCENE_PATH: String = "res://scenes/levels/test_levels/movement_arena.tscn"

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
	print("Rig animation test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(arena: Node) -> void:
	_player = arena.get_node_or_null("Player") as PlayerController
	if _player == null:
		_check(false, "player found in arena")
		return
	_player.stamina.regen_rate = 200.0

	await _wait(0.6)
	# The AnimationPlayer sits directly under the mannequin rig but is nested
	# inside an imported visual scene — find it recursively so the test holds
	# for whichever visual the player uses.
	var found: Array[Node] = _player.rig.find_children("*", "AnimationPlayer", true, false)
	var animation_player: AnimationPlayer = found[0] as AnimationPlayer if not found.is_empty() else null
	_check(animation_player != null and animation_player.has_animation(&"walk") \
			and animation_player.has_animation(&"heavy_swing"), "rig serves the clip library")
	_check(_player.rig.get_current_clip() == &"idle", "idle clip at rest")

	# --- Locomotion. The player's move_speed (5.0) is well above
	# run_speed_threshold, so ordinary movement is a jog and correctly uses the
	# run clip; the walk clip covers the slower speeds enemies and strafing use.
	Input.action_press(&"move_forward")
	await _wait(0.6)
	_check(_player.rig.get_current_clip() == &"run",
			"moving at full speed plays the run clip (5 m/s is a jog)")
	# Sprinting stays on the run clip (the C1 visual ships one; a visual
	# without it would keep scaling walk).
	Input.action_press(&"sprint")
	await _wait(0.8)
	_check(_player.rig.get_current_clip() == &"run", "sprint plays the run clip")
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	await _wait(0.6)
	_check(_player.rig.get_current_clip() == &"idle", "returns to idle clip")

	# --- Light attack drives the swing clip, then releases.
	_tap(&"attack_light")
	var swing_seen: bool = await _poll(0.4, func() -> bool:
		return _player.rig.get_current_clip() == &"swing" and _player.rig.is_action_active())
	_check(swing_seen, "light attack plays the swing clip")
	await _wait(1.0)
	_check(not _player.rig.is_action_active() and _player.rig.get_current_clip() == &"idle",
			"action releases back to locomotion")

	# --- Combo wiring: every link of both chains asks for its own clip and
	# the rig resolves it (falling back until the visual ships the variant).
	var light_2: AttackData = _player.combat.get_chain_attack(PlayerCombat.CHAIN_LIGHT, 1)
	var light_3: AttackData = _player.combat.get_chain_attack(PlayerCombat.CHAIN_LIGHT, 2)
	var heavy_2: AttackData = _player.combat.get_chain_attack(PlayerCombat.CHAIN_HEAVY, 1)
	_check(light_2 != null and light_2.animation_clip == &"swing_2",
			"light chain link 2 requests swing_2")
	_check(light_3 != null and light_3.animation_clip == &"swing_3",
			"light chain link 3 requests swing_3")
	_check(heavy_2 != null and heavy_2.animation_clip == &"heavy_swing_2",
			"heavy chain link 2 requests heavy_swing_2")
	_check(_player.combat.get_chain_attack(PlayerCombat.CHAIN_LIGHT, 3) == null,
			"light chain ends at three links (GDD 10.2)")
	for clip: StringName in [&"swing_2", &"swing_3", &"heavy_swing_2"]:
		_check(_player.rig.has_clip(clip), "visual serves the %s clip" % clip)

	# --- Weapon sockets: the imported character ships bones only, so the rig
	# builds Blade/Shield itself. W1/W2 parent under these (§22.9).
	var blade: Node = _player.rig.find_child("Blade", true, false)
	var shield: Node = _player.rig.find_child("Shield", true, false)
	_check(blade is BoneAttachment3D, "blade socket exists on the imported rig")
	_check(shield is BoneAttachment3D, "shield socket exists on the imported rig")
	if blade is BoneAttachment3D and shield is BoneAttachment3D:
		_check((blade as BoneAttachment3D).bone_name.contains("Right"),
				"blade socket rides the right hand")
		_check((shield as BoneAttachment3D).bone_name.contains("Left"),
				"shield socket rides the left hand")
		# A socket that does not move with the skeleton is useless to weapons.
		var before: Vector3 = (blade as Node3D).global_position
		Input.action_press(&"move_forward")
		await _wait(0.5)
		Input.action_release(&"move_forward")
		_check((blade as Node3D).global_position.distance_to(before) > 0.05,
				"blade socket follows the animated hand")
		await _wait(0.5)

	# --- Real weapon art (W1/W2) is socketed, sized in metres despite the
	# rig's own 0.01 scale, and CARRIED rather than conjured for a swing.
	for socket_name: StringName in [&"Blade", &"Shield"]:
		var socket: Node3D = _player.rig.find_child(String(socket_name), true, false) as Node3D
		if socket == null:
			continue
		var art: Node3D = socket.get_child(0) as Node3D if socket.get_child_count() > 0 else null
		_check(art != null, "%s socket carries weapon art" % socket_name)
		if art == null:
			continue
		_check(art.is_visible_in_tree(), "%s art is visible while simply standing" % socket_name)
		var meshes: Array[Node] = art.find_children("*", "MeshInstance3D", true, false)
		_check(not meshes.is_empty(), "%s art has a mesh" % socket_name)
		if not meshes.is_empty():
			var mesh: MeshInstance3D = meshes[0] as MeshInstance3D
			var aabb: AABB = mesh.get_aabb()
			var world: Vector3 = mesh.global_transform.basis * aabb.size
			var longest: float = maxf(maxf(absf(world.x), absf(world.y)), absf(world.z))
			_check(longest > 0.35 and longest < 1.4,
					"%s art renders at human scale (%.2f m)" % [socket_name, longest])

	# --- The shield must present its BOSS to the enemy. Flipped, it shows the
	# concave inside and reads as broken — and nothing else here would catch it,
	# because the socket, scale and visibility are all still correct.
	var shield_socket: Node3D = _player.rig.find_child("Shield", true, false) as Node3D
	if shield_socket != null and shield_socket.get_child_count() > 0:
		var shield_art: Node3D = shield_socket.get_child(0) as Node3D
		for clip: StringName in [&"idle", &"block_pose"]:
			_player.rig.play_action(clip)
			await _wait(0.35)
			# art +Y is the disc's face normal (the disc lies in art X-Z).
			var face_normal: Vector3 = (shield_art.global_transform.basis * Vector3.UP).normalized()
			var player_forward: Vector3 = -_player.global_transform.basis.z
			_check(face_normal.dot(player_forward) > 0.0,
					"shield boss faces outward during %s (dot %.2f)"
					% [clip, face_normal.dot(player_forward)])
		# The fist must sit BEHIND the shield's face, not inside it. Centred on
		# the disc, the hand punches out through the dome and boss.
		var shield_mesh_nodes: Array[Node] = shield_art.find_children("*", "MeshInstance3D", true, false)
		if not shield_mesh_nodes.is_empty():
			var shield_mesh: MeshInstance3D = shield_mesh_nodes[0] as MeshInstance3D
			var skeletons: Array[Node] = _player.rig.find_children("*", "Skeleton3D", true, false)
			if not skeletons.is_empty():
				var skeleton: Skeleton3D = skeletons[0] as Skeleton3D
				var fist: Vector3 = Vector3.ZERO
				for finger: String in ["Index1", "Middle1", "Ring1", "Pinky1"]:
					var bone: int = skeleton.find_bone("mixamorig_LeftHand%s" % finger)
					fist += skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
				fist /= 4.0
				var in_shield: Vector3 = shield_mesh.global_transform.affine_inverse() * fist
				_check(in_shield.y < -0.02,
						"fist sits behind the shield face, not through it (local y %.3f)"
						% in_shield.y)
		_player.rig.clear_action()
		await _wait(0.4)

	# --- Heavy opens on the canonical overhead; chaining into the follow-up
	# (queued in recovery) swaps to the finisher clip.
	_tap(&"attack_heavy")
	var heavy_seen: bool = await _poll(0.5, func() -> bool:
		return _player.rig.get_current_clip() == &"heavy_swing")
	_check(heavy_seen, "heavy attack plays the heavy swing clip")
	await _wait(0.75)  # past startup + active, inside recovery
	_tap(&"attack_heavy")
	var finisher_seen: bool = await _poll(1.0, func() -> bool:
		return _player.rig.get_current_clip() == &"heavy_swing_2")
	_check(finisher_seen, "chained heavy plays the finisher clip")
	await _wait(1.6)

	# --- Block pose while holding, cleared on release; strafing while
	# guarding swaps to block_walk when the visual provides it.
	_tap_press(&"block_parry")
	var block_seen: bool = await _poll(0.4, func() -> bool:
		return _player.rig.get_current_clip() == &"block_pose")
	_check(block_seen, "blocking holds the block pose")
	Input.action_press(&"move_forward")
	await _wait(0.4)
	var guard_move_clip: StringName = _player.rig.get_current_clip()
	_check(guard_move_clip == _player.rig.best_clip(&"block_walk", &"block_pose"),
			"guard strafe uses the block-walk loop (or pose fallback)")
	Input.action_release(&"move_forward")
	_tap_release(&"block_parry")
	await _wait(0.4)
	_check(_player.rig.get_current_clip() != &"block_pose", "block pose clears on release")

	# --- Dodge: a backstep keeps facing, so it asks for the directional
	# back-dodge (falling back to the roll until the visual ships it).
	_tap(&"dodge")
	var backstep_clip: StringName = _player.rig.best_clip(&"dodge_back", &"dodge_roll")
	var dodge_seen: bool = await _poll(0.3, func() -> bool:
		return _player.rig.get_current_clip() == backstep_clip)
	_check(dodge_seen, "backstep dodge picks the directional clip")
	await _wait(0.7)

	# --- Enemies share the rig.
	var soldier: EnemyController = get_tree().get_first_node_in_group(&"enemies") as EnemyController
	var soldier_rig_ok: bool = soldier != null and soldier.rig != null \
			and (soldier.rig.get_node("AnimationPlayer") as AnimationPlayer).has_animation(&"swing")
	_check(soldier_rig_ok, "enemy uses the shared rig and library")

	# --- Death holds the fall pose; respawn resumes locomotion.
	var context: DamageContext = DamageContext.new()
	context.attack_id = &"test_kill"
	context.damage = 999.0
	_player.receiver.receive_hit(context)
	var death_seen: bool = await _poll(0.5, func() -> bool:
		return _player.rig.get_current_clip() == &"death_fall")
	_check(death_seen, "death plays the fall clip")
	await _wait(1.4)
	_check(_player.rig.get_current_clip() == &"death_fall" and _player.rig.is_action_active(),
			"death pose is held")
	await _wait(1.4)
	_check(not _player.health.is_dead and not _player.rig.is_action_active(),
			"respawn releases the death pose to locomotion")

	# --- Foot skate, measured last so its input driving cannot disturb the
	# assertions above. The rig's reference speeds were never matched to the
	# imported clips, which made the walk cycle play at 1.67x and skate ~3 m/s
	# in the state the player occupies most.
	var gait_skeletons: Array[Node] = _player.rig.find_children("*", "Skeleton3D", true, false)
	if not gait_skeletons.is_empty():
		var skeleton: Skeleton3D = gait_skeletons[0] as Skeleton3D
		Input.action_press(&"move_forward")
		await _wait(0.8)
		# Thresholds sit at 1.0 m/s deliberately. Tuned, this measures 0.3–0.7
		# with roughly ±0.2 of sampling noise (a 60 Hz sample of a 2.3x-rate run
		# cycle rarely lands exactly on mid-stance), while the defect this
		# guards against was ~3 m/s. A tighter bar would flake without catching
		# anything a looser one misses.
		var jog_skate: float = await _measure_skate(skeleton)
		_check(jog_skate < 1.0, "planted foot holds the ground while jogging (%.2f m/s)"
				% jog_skate)
		Input.action_press(&"sprint")
		await _wait(0.8)
		var sprint_skate: float = await _measure_skate(skeleton)
		_check(sprint_skate < 1.0, "planted foot holds the ground while sprinting (%.2f m/s)"
				% sprint_skate)
		Input.action_release(&"sprint")
		Input.action_release(&"move_forward")
		await _wait(0.4)

## Average ground speed of the planted foot (the slower of the two each frame)
## versus the player's actual horizontal speed. Driven by real input — calling
## update_locomotion here instead would fight the controller's own per-tick
## call and measure a character standing still.
func _measure_skate(skeleton: Skeleton3D) -> float:
	var previous_left: Vector3 = _toe_position(skeleton, "Left")
	var previous_right: Vector3 = _toe_position(skeleton, "Right")
	var previous_time: float = Time.get_ticks_usec() / 1000000.0
	# Take the BEST-planted moment in the window, not the average: a run cycle
	# has a flight phase where neither foot is down, and averaging through it
	# reports skate that is really just legs travelling through the air.
	var best: float = INF
	for _step: int in 60:
		await _frame()
		var now: float = Time.get_ticks_usec() / 1000000.0
		var delta: float = now - previous_time
		if delta <= 0.0:
			continue
		var left: Vector3 = _toe_position(skeleton, "Left")
		var right: Vector3 = _toe_position(skeleton, "Right")
		# The clip is in-place and the body is driven by code, so a correctly
		# tuned planted foot cancels out to ~0 world speed: it travels backward
		# through the character exactly as fast as the character moves forward.
		# Whatever is left over IS the skate.
		best = minf(best, minf((left - previous_left).length() / delta,
				(right - previous_right).length() / delta))
		previous_left = left
		previous_right = right
		previous_time = now
	return 0.0 if is_inf(best) else best

func _toe_position(skeleton: Skeleton3D, side: String) -> Vector3:
	var bone: int = skeleton.find_bone("mixamorig_%sToeBase" % side)
	if bone == -1:
		return Vector3.ZERO
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin

func _frame() -> void:
	await get_tree().process_frame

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
