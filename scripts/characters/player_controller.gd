class_name PlayerController
extends CharacterBody3D
## Player actor (M1 scope: locomotion only).
## Owns the movement math; the child StateMachine decides which movement runs.
## Combat, health, and stamina components arrive with the combat sandbox (M2).

@export var stats: CharacterStats
@export var camera_rig_path: NodePath

@onready var state_machine: ActorStateMachine = $StateMachine
@onready var targeting: TargetingComponent = $Components/TargetingComponent
@onready var health: HealthComponent = $Components/HealthComponent
@onready var stamina: StaminaComponent = $Components/StaminaComponent
@onready var combat: PlayerCombat = $Combat/CombatController

var _camera_rig: CameraRig
var _last_move_direction: Vector3 = Vector3.FORWARD

func _ready() -> void:
	if stats == null:
		push_error("PlayerController: 'stats' CharacterStats resource is required; using defaults.")
		stats = CharacterStats.new()
	_camera_rig = get_node_or_null(camera_rig_path) as CameraRig
	if _camera_rig == null:
		push_warning("PlayerController: camera_rig_path not set; movement falls back to world axes.")
	state_machine.setup(self)

func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	state_machine.physics_update(delta)
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"lock_on"):
		targeting.toggle_lock()
	state_machine.handle_input(event)

func get_move_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")

## Camera-relative direction on the ground plane. Length follows input
## magnitude (<= 1) so analog sticks scale speed.
func get_camera_relative_direction(move_input: Vector2) -> Vector3:
	var forward: Vector3 = Vector3.FORWARD
	var right: Vector3 = Vector3.RIGHT
	if _camera_rig != null:
		var yaw_basis: Basis = _camera_rig.get_yaw_basis()
		forward = -yaw_basis.z
		right = yaw_basis.x
	var direction: Vector3 = right * move_input.x - forward * move_input.y
	direction.y = 0.0
	return direction

func move_with_input(move_input: Vector2, top_speed: float, delta: float) -> void:
	var direction: Vector3 = get_camera_relative_direction(move_input)
	var target_velocity: Vector3 = direction * top_speed
	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(target_velocity, stats.acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if direction.length_squared() > 0.0025:
		_last_move_direction = direction.normalized()

func decelerate(delta: float) -> void:
	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(Vector3.ZERO, stats.deceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

func get_horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()

## Rotate the body: toward the lock-on target when locked, otherwise toward
## the last movement direction. Exponential smoothing is frame-rate independent.
func rotate_toward_focus(delta: float) -> void:
	var focus: Vector3
	if targeting.is_locked():
		focus = targeting.current_target.global_position - global_position
	else:
		focus = _last_move_direction
	focus.y = 0.0
	if focus.length_squared() < 0.001:
		return
	var target_yaw: float = atan2(-focus.x, -focus.z)
	var turn_weight: float = 1.0 - exp(-stats.rotation_speed * delta)
	rotation.y = lerp_angle(rotation.y, target_yaw, turn_weight)

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
