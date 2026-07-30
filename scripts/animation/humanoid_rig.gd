class_name HumanoidRig
extends Node3D
## The shared character rig (GDD §19.2 one humanoid foundation) and its
## animation controller (§22.9: one controlled source of animation state).
## Player, enemies, and NPCs all instance this scene; gameplay code only
## calls this API, so character models and authored animations swap in
## without touching actors or states.
##
## Visual seam (M7 import pass, §19.2/§22.9): with visual_scene unset, the
## built-in box mannequin plays the code-built RigAnimations library.
## Assigning visual_scene — an imported character scene (GLB: Skeleton3D +
## skinned meshes + an AnimationPlayer whose clips use the
## RigAnimations.CANONICAL_CLIPS names, per docs/ART_ASSET_LIST.md) —
## replaces the mannequin. Weapon mounts are discovered by node name
## (Blade / Shield, e.g. under BoneAttachment3D sockets). Enemy variants
## carry their model in EnemyProfile.visual_scene.
##
## Locomotion (idle/walk) runs automatically from update_locomotion();
## actions are one-shot clips, optionally time-scaled to gameplay durations
## (AttackData stays the timing source of truth until §20.4 animation
## events land with authored clips).

const FLASH_RESTORE_SECONDS: float = 0.2
const BLADE_ACTIVE_COLOR: Color = Color(1.0, 0.95, 0.72)

@export var base_color: Color = Color(0.45, 0.47, 0.35)
## Imported character scene replacing the mannequin internals (null = the
## placeholder mannequin). Swappable at runtime via set_visual_scene().
@export var visual_scene: PackedScene = null
## Speed (m/s) the walk clip was authored for; walk playback scales
## against it. Retune per imported character if its cycle differs.
@export var walk_reference_speed: float = 3.0
## Above this speed locomotion switches to the run clip (sprint). Sits
## between the player's move (5) and sprint (8) speeds; enemies stay below
## it, and a visual without a run clip keeps scaling walk instead.
@export var run_speed_threshold: float = 6.5
## Speed (m/s) the run clip was authored for (same contract as walk).
@export var run_reference_speed: float = 6.0
## Weapon art parented under the Blade/Shield sockets (§19.2 W1/W2). Null
## leaves the socket empty — which is how the box mannequin and every unarmed
## character stay exactly as they were.
@export var blade_scene: PackedScene = null
@export var shield_scene: PackedScene = null
## Fit to the hand. Hand bones differ per skeleton and per weapon, so the fit
## is DATA rather than baked into the mesh — retune here, never re-export.
@export var blade_position: Vector3 = Vector3.ZERO
@export var blade_rotation_degrees: Vector3 = Vector3.ZERO
@export var shield_position: Vector3 = Vector3.ZERO
@export var shield_rotation_degrees: Vector3 = Vector3.ZERO

## Cross-fade into a one-shot action. Short on purpose: an attack's startup
## and a hit reaction must register on the frame they happen (§20.1 combat
## clarity), so this buys smoothness without softening the read.
@export var action_blend_seconds: float = 0.12
## Cross-fade between locomotion clips, where nothing needs to read sharply
## and popping between idle/walk/run is the thing that looks cheap.
@export var locomotion_blend_seconds: float = 0.25
## Yaw (degrees) applied to an imported visual so its front matches the
## rig's forward (−Z, per GDD §10). Mixamo characters face +Z, so they
## need 180. The box mannequin already faces −Z (offset 0).
@export var visual_yaw_degrees: float = 0.0

var _player: AnimationPlayer = null
var _visual_root: Node3D = null
var _body_materials: Array[BaseMaterial3D] = []
var _restore_colors: PackedColorArray = PackedColorArray()
var _blade: Node3D = null
var _shield: Node3D = null
var _blade_material: BaseMaterial3D = null
var _blade_base_color: Color = Color.WHITE
## Bare clip name -> qualified animation key (handles imported libraries
## that namespace their clips, e.g. "chars/idle").
var _clip_names: Dictionary = {}
var _tint_override: bool = false
var _tint_color: Color = Color.WHITE
var _identity_applied: bool = false
var _flash_tween: Tween = null
var _action_active: bool = false
var _action_hold: bool = false
var _current_clip: StringName = &""
var _blade_shown: bool = false
var _shield_shown: bool = false
## True once real weapon art is socketed. The placeholder blade was conjured
## for the duration of a swing, which is fine for a floating box but wrong for
## a carried weapon — so with real art the show/hide calls from combat states
## become no-ops and the kit stays in hand (§19.2 W1/W2).
var _weapons_persistent: bool = false

func _ready() -> void:
	if visual_scene != null:
		set_visual_scene(visual_scene)
	else:
		_setup_mannequin()

# --- Visual seam (M7) --------------------------------------------------------

## Swaps the visible character for an imported scene. Reapplies identity
## color (when one was set), tint, and blade/shield visibility, so it is
## safe to call at spawn or at runtime.
func set_visual_scene(scene: PackedScene) -> void:
	if scene == null:
		return
	var instance: Node = scene.instantiate()
	var root: Node3D = instance as Node3D
	if root == null:
		push_error("HumanoidRig: visual_scene root must be a Node3D; keeping current visual.")
		instance.free()
		return
	visual_scene = scene
	_teardown_current_visual()
	add_child(root)
	root.rotation.y = deg_to_rad(visual_yaw_degrees)  # align imported front to −Z (§10)
	_visual_root = root
	_bind_player(_find_animation_player(root))
	_find_mounts(root)
	_setup_materials(root)
	_reapply_state()

func _setup_mannequin() -> void:
	_visual_root = self
	var mannequin_player: AnimationPlayer = get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if mannequin_player != null:
		mannequin_player.add_animation_library(&"", RigAnimations.build_library())
	_bind_player(mannequin_player)
	_find_mounts(self)
	_setup_materials(self)
	# The mannequin's authored albedo is the export default; applying it
	# keeps pre-M7 behavior (tweaked exports show immediately).
	_apply_body_color(base_color)

func _teardown_current_visual() -> void:
	_kill_flash()
	_body_materials.clear()
	_restore_colors = PackedColorArray()
	_clip_names.clear()
	_blade = null
	_shield = null
	_blade_material = null
	_action_active = false
	_action_hold = false
	_current_clip = &""
	if _visual_root != null and _visual_root != self:
		remove_child(_visual_root)
		_visual_root.queue_free()
	# The mannequin's internals are direct children of the rig scene.
	for child_name: String in ["Hips", "AnimationPlayer"]:
		var child: Node = get_node_or_null(NodePath(child_name))
		if child != null:
			remove_child(child)
			child.queue_free()
	_visual_root = null
	_player = null

func _bind_player(player: AnimationPlayer) -> void:
	_player = player
	if _player == null:
		push_error("HumanoidRig: visual has no AnimationPlayer; actions will not play.")
		return
	if not _player.animation_finished.is_connected(_on_animation_finished):
		_player.animation_finished.connect(_on_animation_finished)
	_index_clips()
	_apply_loops()
	var missing: PackedStringArray = PackedStringArray()
	for clip: StringName in RigAnimations.CANONICAL_CLIPS:
		if not _clip_names.has(clip):
			missing.append(String(clip))
	if not missing.is_empty():
		push_warning("HumanoidRig: visual is missing canonical clips: %s (see docs/ART_ASSET_LIST.md)."
				% ", ".join(missing))

## Held/continuous poses must loop or animation_finished fires and the
## action clears itself (idle/walk while moving, block while guarding).
## Imported clips import non-looping by default; the mannequin's code-built
## clips already loop, so this is a no-op there.
const LOOPING_CLIPS: Array[StringName] = [&"idle", &"walk", &"run", &"block_pose", &"block_walk"]

func _apply_loops() -> void:
	for clip: StringName in LOOPING_CLIPS:
		var resolved: StringName = _clip_names.get(clip, clip)
		if _player.has_animation(resolved):
			var animation: Animation = _player.get_animation(resolved)
			if animation.loop_mode == Animation.LOOP_NONE:
				animation.loop_mode = Animation.LOOP_LINEAR

func _index_clips() -> void:
	_clip_names.clear()
	for library_name: StringName in _player.get_animation_library_list():
		var library: AnimationLibrary = _player.get_animation_library(library_name)
		for clip_name: StringName in library.get_animation_list():
			var qualified: StringName = clip_name if library_name == &"" \
					else StringName(String(library_name) + "/" + String(clip_name))
			if not _clip_names.has(clip_name):
				_clip_names[clip_name] = qualified
			_clip_names[qualified] = qualified

func _find_animation_player(root: Node) -> AnimationPlayer:
	var found: Array[Node] = root.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if not found.is_empty() else null

## Hand bones to socket weapons onto, in preference order. A skeleton that
## names its bones differently is supported by extending these lists, not by
## re-authoring every character asset.
const BLADE_BONES: PackedStringArray = ["mixamorig_RightHand", "RightHand", "hand.R", "Hand_R"]
const SHIELD_BONES: PackedStringArray = ["mixamorig_LeftHand", "LeftHand", "hand.L", "Hand_L"]

func _find_mounts(root: Node) -> void:
	_blade = root.find_child("Blade", true, false) as Node3D
	_shield = root.find_child("Shield", true, false) as Node3D
	# An imported character usually ships bones and nothing else, so build the
	# sockets it lacks. Weapon art (W1/W2) parents under these, and gameplay
	# code keeps talking only to Blade/Shield either way (§22.9).
	if _blade == null:
		_blade = _create_bone_socket(root, "Blade", BLADE_BONES)
	if _shield == null:
		_shield = _create_bone_socket(root, "Shield", SHIELD_BONES)
	_attach_weapon(_blade, blade_scene, blade_position, blade_rotation_degrees)
	_attach_weapon(_shield, shield_scene, shield_position, shield_rotation_degrees)
	_blade_material = null
	if _blade == null:
		return
	var blade_mesh: MeshInstance3D = _blade as MeshInstance3D
	if blade_mesh == null:
		var blade_meshes: Array[Node] = _blade.find_children("*", "MeshInstance3D", true, false)
		if not blade_meshes.is_empty():
			blade_mesh = blade_meshes[0] as MeshInstance3D
	if blade_mesh == null:
		return
	var source: BaseMaterial3D = _surface_material(blade_mesh, 0)
	if source != null:
		_blade_material = source.duplicate() as BaseMaterial3D
		blade_mesh.set_surface_override_material(0, _blade_material)
		_blade_base_color = _blade_material.albedo_color

## Attaches an empty socket to the first candidate bone the skeleton has, or
## returns null when the visual has no skeleton (the box mannequin, which
## ships its own Blade/Shield nodes and never reaches here).
func _create_bone_socket(root: Node, socket_name: String, candidates: PackedStringArray) -> Node3D:
	var skeletons: Array[Node] = root.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return null
	var skeleton: Skeleton3D = skeletons[0] as Skeleton3D
	for bone_name: String in candidates:
		if skeleton.find_bone(bone_name) == -1:
			continue
		var socket: BoneAttachment3D = BoneAttachment3D.new()
		socket.name = socket_name
		skeleton.add_child(socket)
		socket.bone_name = bone_name  # set after reparent so the skeleton resolves
		return socket
	push_warning("HumanoidRig: no bone found for the %s socket; weapons will not attach."
			% socket_name)
	return null

## Parents weapon art under a socket. The socket keeps ownership of
## visibility and tinting, so combat code still only calls set_blade_visible()
## and never learns that a real weapon exists (§22.9).
func _attach_weapon(socket: Node3D, scene: PackedScene, offset: Vector3,
		rotation_offset: Vector3) -> void:
	if socket == null or scene == null:
		return
	var instance: Node = scene.instantiate()
	var art: Node3D = instance as Node3D
	if art == null:
		push_error("HumanoidRig: weapon scene root must be a Node3D.")
		instance.free()
		return
	socket.add_child(art)
	# An imported skeleton carries its own scale (the C1 rig sits at 0.01), so a
	# socket child authored in metres would render 100x too small. Counter the
	# socket's scale so weapon art is always modelled at true size, whatever
	# rig it hangs off.
	var socket_scale: Vector3 = socket.global_transform.basis.get_scale()
	art.scale = Vector3(
			1.0 / maxf(absf(socket_scale.x), 0.0001),
			1.0 / maxf(absf(socket_scale.y), 0.0001),
			1.0 / maxf(absf(socket_scale.z), 0.0001))
	art.position = offset / maxf(absf(socket_scale.x), 0.0001)
	art.rotation_degrees = rotation_offset
	_weapons_persistent = true

func _reapply_state() -> void:
	if _identity_applied:
		set_base_color(base_color)
	if _tint_override:
		_apply_albedo(_tint_color)
	set_blade_visible(_blade_shown)
	set_shield_visible(_shield_shown)

# --- Animation API -----------------------------------------------------------

## Called every physics tick by the owning actor; ignored during actions.
func update_locomotion(speed: float) -> void:
	if _action_active:
		return
	if speed < 0.2:
		_play_clip(&"idle", 1.0)
	elif speed > run_speed_threshold and has_clip(&"run"):
		# Upper clamp covers sprint: at 8 m/s against a 3.6 m/s clip the ratio
		# is 2.22, and clamping at 2.0 left ~0.7 m/s of visible foot skate.
		_play_clip(&"run", clampf(speed / maxf(run_reference_speed, 0.1), 0.6, 2.4))
	else:
		_play_clip(&"walk", clampf(speed / maxf(walk_reference_speed, 0.1), 0.6, 2.4))

## True when the current visual serves this clip (bare or namespaced).
func has_clip(clip: StringName) -> bool:
	return _player != null and _player.has_animation(_resolve_clip(clip))

## The preferred clip when the visual provides it, else the fallback —
## how states use OPTIONAL_CLIPS without caring what the asset shipped.
func best_clip(preferred: StringName, fallback: StringName) -> StringName:
	return preferred if has_clip(preferred) else fallback

## Poses that should ease in rather than snap. A shield does not appear, and
## a flask does not teleport to the mouth — but a flinch has to land on the
## frame the hit does, so it stays under the default.
const CLIP_BLEND_OVERRIDES: Dictionary = {
	&"flinch": 0.05,
	&"block_pose": 0.18,
	&"block_walk": 0.18,
	&"heal_drink": 0.20,
	&"death_fall": 0.15,
}

## Plays a one-shot clip. duration > 0 time-scales the clip to it; hold
## keeps the final pose (death) instead of resuming locomotion. blend < 0
## takes the per-clip default — callers pass one only when the transition
## itself carries meaning (a combo link flowing out of the previous swing).
func play_action(clip: StringName, duration: float = -1.0, hold: bool = false,
		blend: float = -1.0) -> void:
	var resolved: StringName = _resolve_clip(clip)
	if _player == null or not _player.has_animation(resolved):
		push_warning("HumanoidRig: unknown clip '%s'." % clip)
		return
	_action_active = true
	_action_hold = hold
	var playback_scale: float = 1.0
	if duration > 0.0:
		var animation: Animation = _player.get_animation(resolved)
		playback_scale = animation.length / maxf(duration, 0.05)
	_player.speed_scale = playback_scale
	var blend_time: float = blend
	if blend_time < 0.0:
		blend_time = float(CLIP_BLEND_OVERRIDES.get(clip, action_blend_seconds))
	_player.play(resolved, blend_time)
	_current_clip = clip

func clear_action() -> void:
	_action_active = false
	_action_hold = false
	if _player != null:
		_player.speed_scale = 1.0

func is_action_active() -> bool:
	return _action_active

func get_current_clip() -> StringName:
	return _current_clip

func _resolve_clip(clip: StringName) -> StringName:
	return _clip_names.get(clip, clip)

func _play_clip(clip: StringName, speed: float) -> void:
	var resolved: StringName = _resolve_clip(clip)
	if _player == null or not _player.has_animation(resolved):
		return
	_player.speed_scale = speed
	if _current_clip != clip:
		_current_clip = clip
		_player.play(resolved, locomotion_blend_seconds)

func _on_animation_finished(_animation: StringName) -> void:
	if _action_active and not _action_hold:
		clear_action()

# --- Visual identity, tint, and flash ---------------------------------------

## Identity color (§19.2 color grouping). On the mannequin this is the flat
## body color; on imported characters it modulates the authored textures.
func set_base_color(color: Color) -> void:
	base_color = color
	_identity_applied = true
	_apply_body_color(color)

func _apply_body_color(color: Color) -> void:
	for i: int in _restore_colors.size():
		_restore_colors[i] = color
	if not _tint_override:
		_apply_albedo(color)

## Persistent tint (enemy telegraph, corpse gray) until clear_tint().
func set_tint(color: Color) -> void:
	_tint_override = true
	_tint_color = color
	_kill_flash()
	_apply_albedo(color)

func clear_tint() -> void:
	_tint_override = false
	_kill_flash()
	_restore_albedo()

## Brief impact flash, returning to the current tint or identity color.
func flash(color: Color) -> void:
	if _body_materials.is_empty():
		return
	_kill_flash()
	_apply_albedo(color)
	_flash_tween = create_tween().set_parallel(true)
	for i: int in _body_materials.size():
		var restore: Color = _tint_color if _tint_override else _restore_colors[i]
		_flash_tween.tween_property(_body_materials[i], "albedo_color", restore, FLASH_RESTORE_SECONDS)

func set_blade_visible(shown: bool) -> void:
	_blade_shown = shown or _weapons_persistent
	if _blade != null:
		_blade.visible = _blade_shown

func set_blade_active(active: bool) -> void:
	if _blade_material != null:
		_blade_material.albedo_color = BLADE_ACTIVE_COLOR if active else _blade_base_color

func set_shield_visible(shown: bool) -> void:
	_shield_shown = shown or _weapons_persistent
	if _shield != null:
		_shield.visible = _shield_shown

func _apply_albedo(color: Color) -> void:
	for material: BaseMaterial3D in _body_materials:
		material.albedo_color = color

func _restore_albedo() -> void:
	for i: int in _body_materials.size():
		_body_materials[i].albedo_color = _restore_colors[i]

func _setup_materials(root: Node3D) -> void:
	# Duplicate each distinct source material once (shared sources stay
	# shared) so tint/flash recolor the whole figure; weapon mounts keep
	# their own materials. Sources come from instance overrides or, as GLB
	# imports author them, from the mesh surfaces themselves.
	_body_materials.clear()
	_restore_colors = PackedColorArray()
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(root, meshes)
	var duplicated: Dictionary = {}
	for mesh_instance: MeshInstance3D in meshes:
		if _is_under(mesh_instance, _blade) or _is_under(mesh_instance, _shield):
			continue
		for surface: int in mesh_instance.get_surface_override_material_count():
			var source: BaseMaterial3D = _surface_material(mesh_instance, surface)
			if source == null:
				continue
			var copy: BaseMaterial3D
			if duplicated.has(source):
				copy = duplicated[source]
			else:
				copy = source.duplicate() as BaseMaterial3D
				duplicated[source] = copy
				_body_materials.append(copy)
				_restore_colors.append(copy.albedo_color)
			mesh_instance.set_surface_override_material(surface, copy)

func _surface_material(mesh_instance: MeshInstance3D, surface: int) -> BaseMaterial3D:
	var source: Material = mesh_instance.get_surface_override_material(surface)
	if source == null and mesh_instance.mesh != null:
		source = mesh_instance.mesh.surface_get_material(surface)
	return source as BaseMaterial3D

func _collect_meshes(node: Node, into: Array[MeshInstance3D]) -> void:
	for child: Node in node.get_children():
		var mesh_instance: MeshInstance3D = child as MeshInstance3D
		if mesh_instance != null:
			into.append(mesh_instance)
		_collect_meshes(child, into)

func _is_under(node: Node, ancestor: Node) -> bool:
	if ancestor == null:
		return false
	var walker: Node = node
	while walker != null and walker != self:
		if walker == ancestor:
			return true
		walker = walker.get_parent()
	return false

func _kill_flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
