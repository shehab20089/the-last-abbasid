class_name HumanoidRig
extends Node3D
## The shared placeholder character rig (GDD §19.2 one humanoid foundation)
## and its animation controller (§22.9: one controlled source of animation
## state). Player and enemies both instance this scene; gameplay code only
## calls this API, so real character models + authored animations can
## replace the internals without touching actors or states.
##
## Locomotion (idle/walk) runs automatically from update_locomotion();
## actions are one-shot clips, optionally time-scaled to gameplay durations
## (AttackData stays the timing source of truth at placeholder stage).

const FLASH_RESTORE_SECONDS: float = 0.2
const BLADE_ACTIVE_COLOR: Color = Color(1.0, 0.95, 0.72)
const WALK_CLIP_SPEED: float = 3.0  # m/s the walk cycle was authored for

@export var base_color: Color = Color(0.45, 0.47, 0.35)

@onready var _player: AnimationPlayer = $AnimationPlayer
@onready var _blade: MeshInstance3D = $Hips/Torso/ShoulderR/ArmR/WeaponSocket/Blade
@onready var _shield: MeshInstance3D = $Hips/Torso/ShoulderL/ArmL/ShieldSocket/Shield

var _material: StandardMaterial3D = null
var _blade_material: StandardMaterial3D = null
var _blade_base_color: Color = Color.WHITE
var _tint_override: bool = false
var _flash_tween: Tween = null
var _action_active: bool = false
var _action_hold: bool = false
var _current_clip: StringName = &""

func _ready() -> void:
	_player.add_animation_library(&"", RigAnimations.build_library())
	_player.animation_finished.connect(_on_animation_finished)
	_setup_materials()
	set_blade_visible(false)
	set_shield_visible(false)

# --- Animation API -----------------------------------------------------------

## Called every physics tick by the owning actor; ignored during actions.
func update_locomotion(speed: float) -> void:
	if _action_active:
		return
	if speed < 0.2:
		_play_clip(&"idle", 1.0)
	else:
		_play_clip(&"walk", clampf(speed / WALK_CLIP_SPEED, 0.6, 2.4))

## Plays a one-shot clip. duration > 0 time-scales the clip to it; hold
## keeps the final pose (death) instead of resuming locomotion.
func play_action(clip: StringName, duration: float = -1.0, hold: bool = false) -> void:
	if not _player.has_animation(clip):
		push_warning("HumanoidRig: unknown clip '%s'." % clip)
		return
	_action_active = true
	_action_hold = hold
	var playback_scale: float = 1.0
	if duration > 0.0:
		var animation: Animation = _player.get_animation(clip)
		playback_scale = animation.length / maxf(duration, 0.05)
	_player.speed_scale = playback_scale
	_player.play(clip, 0.1)
	_current_clip = clip

func clear_action() -> void:
	_action_active = false
	_action_hold = false
	_player.speed_scale = 1.0

func is_action_active() -> bool:
	return _action_active

func get_current_clip() -> StringName:
	return _current_clip

func _play_clip(clip: StringName, speed: float) -> void:
	_player.speed_scale = speed
	if _current_clip != clip:
		_current_clip = clip
		_player.play(clip, 0.25)

func _on_animation_finished(_animation: StringName) -> void:
	if _action_active and not _action_hold:
		clear_action()

# --- Visual identity, tint, and flash ---------------------------------------

func set_base_color(color: Color) -> void:
	base_color = color
	if _material != null and not _tint_override:
		_material.albedo_color = color

## Persistent tint (enemy telegraph, corpse gray) until clear_tint().
func set_tint(color: Color) -> void:
	_tint_override = true
	_kill_flash()
	if _material != null:
		_material.albedo_color = color

func clear_tint() -> void:
	_tint_override = false
	_kill_flash()
	if _material != null:
		_material.albedo_color = base_color

## Brief impact flash, returning to the current tint or base color.
func flash(color: Color) -> void:
	if _material == null:
		return
	_kill_flash()
	var restore: Color = _material.albedo_color if _tint_override else base_color
	_material.albedo_color = color
	_flash_tween = create_tween()
	_flash_tween.tween_property(_material, "albedo_color", restore, FLASH_RESTORE_SECONDS)

func set_blade_visible(shown: bool) -> void:
	if _blade != null:
		_blade.visible = shown

func set_blade_active(active: bool) -> void:
	if _blade_material != null:
		_blade_material.albedo_color = BLADE_ACTIVE_COLOR if active else _blade_base_color

func set_shield_visible(shown: bool) -> void:
	if _shield != null:
		_shield.visible = shown

func _setup_materials() -> void:
	# One duplicated body material shared by all body meshes so tint/flash
	# affect the whole figure; the blade keeps its own material.
	var body_meshes: Array[MeshInstance3D] = []
	_collect_meshes(self, body_meshes)
	for mesh_instance: MeshInstance3D in body_meshes:
		if mesh_instance == _blade or mesh_instance == _shield:
			continue
		if _material == null:
			var shared: StandardMaterial3D = mesh_instance.get_surface_override_material(0) as StandardMaterial3D
			if shared == null:
				continue
			_material = shared.duplicate() as StandardMaterial3D
			_material.albedo_color = base_color
		mesh_instance.set_surface_override_material(0, _material)
	var blade_shared: StandardMaterial3D = _blade.get_surface_override_material(0) as StandardMaterial3D
	if blade_shared != null:
		_blade_material = blade_shared.duplicate() as StandardMaterial3D
		_blade.set_surface_override_material(0, _blade_material)
		_blade_base_color = _blade_material.albedo_color

func _collect_meshes(node: Node, into: Array[MeshInstance3D]) -> void:
	for child: Node in node.get_children():
		var mesh_instance: MeshInstance3D = child as MeshInstance3D
		if mesh_instance != null:
			into.append(mesh_instance)
		_collect_meshes(child, into)

func _kill_flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
