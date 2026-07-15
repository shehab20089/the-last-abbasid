class_name PerceptionComponent
extends Node3D
## Straightforward enemy senses (GDD §12.2): sight distance, field of view,
## line-of-sight ray, short memory after losing sight, and alert-on-damage.
## Positioned at eye height under the enemy root; faces the owner's -Z.

@export var sight_distance: float = 14.0
@export var field_of_view_degrees: float = 100.0
@export var memory_seconds: float = 3.5
@export var check_interval: float = 0.1

var is_target_visible: bool = false
var last_seen_position: Vector3 = Vector3.ZERO

var _time_since_seen: float = 1e9
var _check_accumulator: float = 0.0
var _target: Node3D = null

func configure(p_sight_distance: float, p_fov_degrees: float, p_memory_seconds: float) -> void:
	sight_distance = p_sight_distance
	field_of_view_degrees = p_fov_degrees
	memory_seconds = p_memory_seconds

func _physics_process(delta: float) -> void:
	_time_since_seen += delta
	_check_accumulator += delta
	if _check_accumulator >= check_interval:
		_check_accumulator = 0.0
		_update_sight()

## True while the target is visible or remembered (GDD §12.2 memory time).
func has_contact() -> bool:
	return _time_since_seen <= memory_seconds

## Force awareness (alert when damaged, or alerted by allies later).
func alert() -> void:
	var target: Node3D = _get_target()
	if target != null:
		last_seen_position = target.global_position
	_time_since_seen = 0.0

func _update_sight() -> void:
	is_target_visible = _compute_visibility()
	if is_target_visible:
		_time_since_seen = 0.0
		last_seen_position = _target.global_position

func _compute_visibility() -> bool:
	var target: Node3D = _get_target()
	if target == null:
		return false
	var player: PlayerController = target as PlayerController
	if player != null and player.health.is_dead:
		return false
	var to_target: Vector3 = target.global_position - global_position
	if to_target.length() > sight_distance:
		return false
	var flat: Vector3 = Vector3(to_target.x, 0.0, to_target.z)
	if flat.length_squared() > 0.0001:
		var facing: Vector3 = -global_transform.basis.z
		facing.y = 0.0
		var cos_half_fov: float = cos(deg_to_rad(field_of_view_degrees * 0.5))
		if facing.normalized().dot(flat.normalized()) < cos_half_fov:
			return false
	# Line-of-sight ray against world geometry only (GDD §12.2).
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			global_position,
			target.global_position + Vector3(0.0, 1.1, 0.0),
			1)  # Layer 1: World
	var hit: Dictionary = space.intersect_ray(query)
	return hit.is_empty()

func _get_target() -> Node3D:
	if _target == null or not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(&"player") as Node3D
	return _target
