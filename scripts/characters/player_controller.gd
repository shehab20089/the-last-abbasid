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
@onready var defense: DefenseComponent = $Components/DefenseComponent
@onready var receiver: DamageReceiver = $Components/DamageReceiver
@onready var healing: HealingComponent = $Components/HealingComponent
@onready var combat: PlayerCombat = $Combat/CombatController
@onready var interaction: InteractionDetector = $InteractionDetector
@onready var _shield: MeshInstance3D = $VisualRoot/Shield
@onready var _body_mesh: MeshInstance3D = $VisualRoot/CharacterModel

const PARRY_FLASH_COLOR: Color = Color(1.0, 0.92, 0.55)
const DAMAGE_FLASH_COLOR: Color = Color(1.0, 0.45, 0.35)
const HEAL_FLASH_COLOR: Color = Color(0.55, 0.9, 0.5)
const PARRY_TIME_DIP_SECONDS: float = 0.12

var _camera_rig: CameraRig
var _last_move_direction: Vector3 = Vector3.FORWARD
var _spawn_transform: Transform3D
var _body_material: StandardMaterial3D = null
var _body_base_color: Color = Color.WHITE
var _flash_tween: Tween = null

func _ready() -> void:
	if stats == null:
		push_error("PlayerController: 'stats' CharacterStats resource is required; using defaults.")
		stats = CharacterStats.new()
	_camera_rig = get_node_or_null(camera_rig_path) as CameraRig
	if _camera_rig == null:
		push_warning("PlayerController: camera_rig_path not set; movement falls back to world axes.")
	_spawn_transform = global_transform
	var shared_material: StandardMaterial3D = _body_mesh.get_surface_override_material(0) as StandardMaterial3D
	if shared_material != null:
		_body_material = shared_material.duplicate() as StandardMaterial3D
		_body_mesh.set_surface_override_material(0, _body_material)
		_body_base_color = _body_material.albedo_color
	receiver.hit_received.connect(_on_hit_received)
	health.died.connect(_on_died)
	state_machine.setup(self)

func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	state_machine.physics_update(delta)
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"lock_on"):
		targeting.toggle_lock()
	if event.is_action_pressed(&"interact"):
		# Interaction only from neutral states (§9.5 interaction lock; the
		# rest animation state can replace this gate later).
		var state_name: StringName = state_machine.get_current_state_name()
		if state_name == &"Idle" or state_name == &"Move":
			interaction.try_interact(self)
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

## Lets states point the free-mode facing (e.g. dodge direction).
func face_direction(direction: Vector3) -> void:
	if direction.length_squared() > 0.0025:
		_last_move_direction = direction.normalized()

func set_shield_visible(shown: bool) -> void:
	if _shield != null:
		_shield.visible = shown

func flash_heal() -> void:
	_flash_body(HEAL_FLASH_COLOR)

## Failure-loop respawn (GDD §7.3): at the last checkpoint when one exists,
## otherwise at the level spawn. Restores healing charges and resets enemies.
func respawn() -> void:
	health.restore_full()
	stamina.restore_full()
	healing.restore_charges()
	velocity = Vector3.ZERO
	if GameSession.has_respawn_point:
		global_transform = GameSession.checkpoint_respawn_transform
	else:
		global_transform = _spawn_transform
	GameSession.request_enemy_reset()

## Routes resolved incoming hits to reactions (GDD §10.5 step 8).
func _on_hit_received(result: DamageResult) -> void:
	if health.is_dead:
		return  # death routing happens in _on_died
	if result.was_parried:
		_flash_body(PARRY_FLASH_COLOR)
		combat.apply_time_dip(PARRY_TIME_DIP_SECONDS)
		return
	if result.caused_guard_break:
		state_machine.transition_to(&"Stagger", {"duration": stats.guard_break_stagger_seconds})
		return
	if result.was_blocked or result.was_missed:
		return
	if result.health_damage > 0.0:
		_flash_body(DAMAGE_FLASH_COLOR)
		var heavy: bool = result.context != null and result.context.attack != null \
				and result.context.attack.causes_heavy_hit_reaction
		var duration: float = stats.heavy_hit_reaction_seconds if heavy else stats.hit_reaction_seconds
		state_machine.transition_to(&"Hit", {"duration": duration})

func _on_died(_context: DamageContext) -> void:
	state_machine.transition_to(&"Dead")

func _flash_body(color: Color) -> void:
	if _body_material == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_body_material.albedo_color = color
	_flash_tween = create_tween()
	_flash_tween.tween_property(_body_material, "albedo_color", _body_base_color, 0.25)
