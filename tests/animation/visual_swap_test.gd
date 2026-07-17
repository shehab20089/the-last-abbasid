extends Node
## Automated test for the M7 visual-swap seam (§19.2/§22.9): a HumanoidRig
## given an imported character scene (Skeleton3D + meshes with mesh-surface
## materials + a namespaced AnimationPlayer clip library + BoneAttachment3D
## weapon mounts — the shape a GLB import produces) must replace the
## mannequin and serve the exact same API: clip playback + time scaling,
## action release/hold, identity color, tint, flash, blade/shield mounts.
## Also covers the runtime swap path used by EnemyProfile.visual_scene and
## that the mannequin fast-path still works without an arena.

const RIG_SCENE_PATH: String = "res://scenes/characters/shared/humanoid_rig.tscn"

const BODY_ALBEDO: Color = Color(0.8, 0.75, 0.7)
const HEAD_ALBEDO: Color = Color(0.6, 0.5, 0.4)
const IDENTITY_OLIVE: Color = Color(0.5, 0.55, 0.3)
const IDENTITY_CRIMSON: Color = Color(0.6, 0.15, 0.15)
const TINT_GRAY: Color = Color(0.35, 0.33, 0.32)
const FLASH_RED: Color = Color(1.0, 0.3, 0.3)

var _failures: int = 0

func _ready() -> void:
	Engine.max_fps = 60
	_run.call_deferred()

func _run() -> void:
	await _test_sequence()
	print("Visual swap test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence() -> void:
	var rig_scene: PackedScene = load(RIG_SCENE_PATH)
	var fake_character: PackedScene = _build_fake_character()

	# --- Mannequin fast-path: unchanged without a visual_scene.
	var mannequin: HumanoidRig = rig_scene.instantiate()
	add_child(mannequin)
	_check(mannequin.get_node_or_null(^"Hips") != null, "mannequin keeps its box internals")
	mannequin.update_locomotion(0.0)
	_check(mannequin.get_current_clip() == &"idle", "mannequin idles from the code-built library")
	mannequin.play_action(&"swing", 0.5)
	_check(mannequin.is_action_active(), "mannequin actions still play")
	mannequin.clear_action()

	# --- Import-shaped visual assigned before entering the tree (editor path).
	var rig: HumanoidRig = rig_scene.instantiate()
	rig.visual_scene = fake_character
	add_child(rig)
	_check(rig.get_node_or_null(^"Hips") == null, "mannequin internals removed on swap")
	_check(rig.find_child("ImportedSoldier", true, false) != null, "imported visual instanced")

	# --- Clip aliasing through the namespaced library + time scaling.
	rig.play_action(&"swing", 0.5)
	var swing_player: AnimationPlayer = _rig_player(rig)
	_check(rig.is_action_active() and rig.get_current_clip() == &"swing",
			"namespaced import clip resolves from the bare name")
	_check(swing_player != null and is_equal_approx(swing_player.speed_scale, 2.0),
			"action time-scales to the gameplay duration")
	await _wait(0.9)
	_check(not rig.is_action_active(), "action releases when the clip finishes")
	rig.update_locomotion(3.0)
	_check(rig.get_current_clip() == &"walk" and is_equal_approx(swing_player.speed_scale, 1.0),
			"locomotion drives the imported walk at reference speed")
	rig.update_locomotion(0.0)

	# --- Missing canonical clip degrades to a warning, not a stuck action.
	rig.play_action(&"heal_drink", 1.0)
	_check(not rig.is_action_active(), "missing clip refuses cleanly (warning only)")

	# --- Hold keeps the death pose.
	rig.play_action(&"death_fall", 0.4, true)
	await _wait(0.8)
	_check(rig.is_action_active() and rig.get_current_clip() == &"death_fall",
			"held action keeps the final pose")
	rig.clear_action()

	# --- Materials: duplicated from mesh surfaces, shared where authored shared.
	var body: MeshInstance3D = rig.find_child("Body", true, false) as MeshInstance3D
	var body_b: MeshInstance3D = rig.find_child("BodyB", true, false) as MeshInstance3D
	var head: MeshInstance3D = rig.find_child("Head", true, false) as MeshInstance3D
	var body_material: BaseMaterial3D = body.get_surface_override_material(0) as BaseMaterial3D
	_check(body_material != null and body_material.albedo_color.is_equal_approx(BODY_ALBEDO),
			"mesh-surface material duplicated into an override")
	_check(body_material == body_b.get_surface_override_material(0),
			"meshes sharing an authored material share one duplicate")
	_check(head.get_surface_override_material(0) != body_material,
			"distinct authored materials stay distinct")
	var authored: BaseMaterial3D = (body.mesh as PrimitiveMesh).material as BaseMaterial3D
	rig.set_base_color(IDENTITY_OLIVE)
	_check(body_material.albedo_color.is_equal_approx(IDENTITY_OLIVE) \
			and (head.get_surface_override_material(0) as BaseMaterial3D).albedo_color.is_equal_approx(IDENTITY_OLIVE),
			"identity color recolors every body material")
	_check(authored.albedo_color.is_equal_approx(BODY_ALBEDO),
			"authored source material untouched by identity color")

	# --- Flash restores to identity; tint overrides and clears.
	rig.flash(FLASH_RED)
	_check(body_material.albedo_color.is_equal_approx(FLASH_RED), "flash recolors immediately")
	await _wait(0.35)
	_check(body_material.albedo_color.is_equal_approx(IDENTITY_OLIVE), "flash restores identity")
	rig.set_tint(TINT_GRAY)
	_check(body_material.albedo_color.is_equal_approx(TINT_GRAY), "tint overrides body color")
	rig.flash(FLASH_RED)
	await _wait(0.35)
	_check(body_material.albedo_color.is_equal_approx(TINT_GRAY), "flash under tint restores the tint")
	rig.clear_tint()
	_check(body_material.albedo_color.is_equal_approx(IDENTITY_OLIVE), "clearing tint restores identity")

	# --- Weapon mounts found by name on bone attachments.
	var blade: MeshInstance3D = rig.find_child("Blade", true, false) as MeshInstance3D
	var shield: MeshInstance3D = rig.find_child("Shield", true, false) as MeshInstance3D
	_check(blade != null and not blade.visible, "imported blade mount starts hidden")
	rig.set_blade_visible(true)
	rig.set_shield_visible(true)
	_check(blade.visible and shield.visible, "blade/shield visibility drives imported mounts")
	rig.set_blade_active(true)
	var blade_material: BaseMaterial3D = blade.get_surface_override_material(0) as BaseMaterial3D
	_check(blade_material != null \
			and blade_material.albedo_color.is_equal_approx(HumanoidRig.BLADE_ACTIVE_COLOR),
			"blade active color applies to the imported blade")
	rig.set_blade_active(false)

	# --- Runtime swap (EnemyProfile.visual_scene path): state carries over.
	var runtime_rig: HumanoidRig = rig_scene.instantiate()
	add_child(runtime_rig)
	_check(runtime_rig.get_node_or_null(^"Hips") != null, "runtime rig starts as the mannequin")
	runtime_rig.set_base_color(IDENTITY_CRIMSON)
	runtime_rig.set_blade_visible(true)
	runtime_rig.set_visual_scene(fake_character)
	_check(runtime_rig.get_node_or_null(^"Hips") == null, "runtime swap removes the mannequin")
	var runtime_body: MeshInstance3D = runtime_rig.find_child("Body", true, false) as MeshInstance3D
	var runtime_material: BaseMaterial3D = runtime_body.get_surface_override_material(0) as BaseMaterial3D
	_check(runtime_material.albedo_color.is_equal_approx(IDENTITY_CRIMSON),
			"identity color re-applies after a runtime swap")
	var runtime_blade: Node3D = runtime_rig.find_child("Blade", true, false) as Node3D
	_check(runtime_blade != null and runtime_blade.visible,
			"blade visibility re-applies after a runtime swap")
	runtime_rig.play_action(&"swing", 0.5)
	_check(runtime_rig.is_action_active(), "actions play on the swapped visual")
	runtime_rig.clear_action()

	# --- EnemyProfile carries the variant model (data, not code).
	var profile: EnemyProfile = EnemyProfile.new()
	profile.visual_scene = fake_character
	_check(profile.visual_scene == fake_character, "EnemyProfile exposes visual_scene")

# --- Fake imported character (the shape a GLB import produces) ---------------

func _build_fake_character() -> PackedScene:
	var root: Node3D = Node3D.new()
	root.name = "ImportedSoldier"

	var skeleton: Skeleton3D = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	root.add_child(skeleton)
	skeleton.add_bone("root")
	skeleton.set_bone_rest(0, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0)))
	skeleton.add_bone("arm_r")
	skeleton.set_bone_parent(1, 0)
	skeleton.set_bone_rest(1, Transform3D(Basis.IDENTITY, Vector3(0.3, 0.4, 0.0)))

	var body_material: StandardMaterial3D = StandardMaterial3D.new()
	body_material.albedo_color = BODY_ALBEDO
	var head_material: StandardMaterial3D = StandardMaterial3D.new()
	head_material.albedo_color = HEAD_ALBEDO
	skeleton.add_child(_mesh_node("Body", body_material))
	skeleton.add_child(_mesh_node("BodyB", body_material))
	skeleton.add_child(_mesh_node("Head", head_material))

	var weapon_socket: BoneAttachment3D = BoneAttachment3D.new()
	weapon_socket.name = "WeaponSocket"
	skeleton.add_child(weapon_socket)
	weapon_socket.bone_name = "arm_r"
	var blade_material: StandardMaterial3D = StandardMaterial3D.new()
	blade_material.albedo_color = Color(0.72, 0.6, 0.32)
	var blade: MeshInstance3D = _mesh_node("Blade", blade_material)
	blade.visible = false
	weapon_socket.add_child(blade)

	var shield_socket: BoneAttachment3D = BoneAttachment3D.new()
	shield_socket.name = "ShieldSocket"
	skeleton.add_child(shield_socket)
	shield_socket.bone_name = "root"
	var shield: MeshInstance3D = _mesh_node("Shield", StandardMaterial3D.new())
	shield.visible = false
	shield_socket.add_child(shield)

	var player: AnimationPlayer = AnimationPlayer.new()
	player.name = "AnimationPlayer"
	root.add_child(player)
	var library: AnimationLibrary = AnimationLibrary.new()
	library.add_animation(&"idle", _clip(2.0, true))
	library.add_animation(&"walk", _clip(1.0, true))
	library.add_animation(&"swing", _bone_clip(1.0))
	library.add_animation(&"heavy_swing", _bone_clip(1.6))
	library.add_animation(&"block_pose", _clip(0.5, true))
	library.add_animation(&"dodge_roll", _clip(0.5, false))
	library.add_animation(&"flinch", _clip(0.3, false))
	library.add_animation(&"death_fall", _clip(1.0, false))
	# heal_drink deliberately missing: the seam must warn, not break.
	player.add_animation_library(&"chars", library)

	_own_tree(root, root)
	var packed: PackedScene = PackedScene.new()
	packed.pack(root)
	root.free()
	return packed

func _mesh_node(mesh_name: String, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.name = mesh_name
	var mesh: BoxMesh = BoxMesh.new()
	mesh.material = material  # material on the mesh surface, as GLB imports author it
	mesh_instance.mesh = mesh
	return mesh_instance

func _clip(length: float, looped: bool) -> Animation:
	var animation: Animation = Animation.new()
	animation.length = length
	if looped:
		animation.loop_mode = Animation.LOOP_LINEAR
	return animation

func _bone_clip(length: float) -> Animation:
	var animation: Animation = _clip(length, false)
	var track: int = animation.add_track(Animation.TYPE_ROTATION_3D)
	animation.track_set_path(track, NodePath("Skeleton3D:arm_r"))
	animation.rotation_track_insert_key(track, 0.0, Quaternion.IDENTITY)
	animation.rotation_track_insert_key(track, length * 0.5,
			Quaternion(Vector3.RIGHT, -1.8))
	animation.rotation_track_insert_key(track, length, Quaternion.IDENTITY)
	return animation

func _own_tree(node: Node, root: Node) -> void:
	for child: Node in node.get_children():
		child.owner = root
		_own_tree(child, root)

# --- Harness -----------------------------------------------------------------

func _rig_player(rig: HumanoidRig) -> AnimationPlayer:
	var found: Array[Node] = rig.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if not found.is_empty() else null

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
