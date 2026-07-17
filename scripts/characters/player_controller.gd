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
@onready var rig: HumanoidRig = $VisualRoot/Rig

const PARRY_FLASH_COLOR: Color = Color(1.0, 0.92, 0.55)
const DAMAGE_FLASH_COLOR: Color = Color(1.0, 0.45, 0.35)
const HEAL_FLASH_COLOR: Color = Color(0.55, 0.9, 0.5)
const PARRY_TIME_DIP_SECONDS: float = 0.12

var _camera_rig: CameraRig
var _last_move_direction: Vector3 = Vector3.FORWARD
var _spawn_transform: Transform3D
## §18 toggle-mode sprint intent; cleared whenever the Sprint state exits.
var _sprint_toggled: bool = false

func _ready() -> void:
	if stats == null:
		push_error("PlayerController: 'stats' CharacterStats resource is required; using defaults.")
		stats = CharacterStats.new()
	_camera_rig = get_node_or_null(camera_rig_path) as CameraRig
	if _camera_rig == null:
		push_warning("PlayerController: camera_rig_path not set; movement falls back to world axes.")
	_spawn_transform = global_transform
	receiver.hit_received.connect(_on_hit_received)
	health.died.connect(_on_died)
	state_machine.setup(self)

func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	state_machine.physics_update(delta)
	move_and_slide()
	rig.update_locomotion(get_horizontal_speed())

func _unhandled_input(event: InputEvent) -> void:
	# §18 hold-or-toggle: lock-on is a toggle by default; in hold mode the
	# lock lives exactly as long as the button is down.
	if event.is_action_pressed(&"lock_on"):
		if GameSettings.lock_on_hold:
			if not targeting.is_locked():
				targeting.toggle_lock()
		else:
			targeting.toggle_lock()
	elif event.is_action_released(&"lock_on") and GameSettings.lock_on_hold:
		targeting.clear_target()
	# §18: in toggle mode a sprint tap arms/disarms the intent; states read
	# wants_sprint() and any sprint exit disarms it (predictable re-tap).
	if event.is_action_pressed(&"sprint") and GameSettings.sprint_toggle:
		_sprint_toggled = not _sprint_toggled
	if event.is_action_pressed(&"interact"):
		# Interaction only from neutral states (§9.5 interaction lock; the
		# rest animation state can replace this gate later).
		var state_name: StringName = state_machine.get_current_state_name()
		if state_name == &"Idle" or state_name == &"Move":
			interaction.try_interact(self)
	state_machine.handle_input(event)

func get_move_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")

## Sprint intent under either §18 input mode (states poll this).
func wants_sprint() -> bool:
	if GameSettings.sprint_toggle:
		return _sprint_toggled
	return Input.is_action_pressed(&"sprint")

func clear_sprint_toggle() -> void:
	_sprint_toggled = false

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
	rig.set_shield_visible(shown)

func flash_heal() -> void:
	rig.flash(HEAL_FLASH_COLOR)

## Failure-loop respawn (GDD §7.3): at the last checkpoint when one exists,
## otherwise at the level spawn. Restores healing charges and resets enemies.
func respawn() -> void:
	health.restore_full()
	stamina.restore_full()
	healing.restore_charges()
	rig.clear_action()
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
		rig.flash(PARRY_FLASH_COLOR)
		combat.apply_time_dip(PARRY_TIME_DIP_SECONDS)
		return
	if result.caused_guard_break:
		state_machine.transition_to(&"Stagger", {"duration": stats.guard_break_stagger_seconds})
		return
	if result.was_blocked or result.was_missed:
		return
	if result.health_damage > 0.0:
		rig.flash(DAMAGE_FLASH_COLOR)
		var heavy: bool = result.context != null and result.context.attack != null \
				and result.context.attack.causes_heavy_hit_reaction
		var duration: float = stats.heavy_hit_reaction_seconds if heavy else stats.hit_reaction_seconds
		state_machine.transition_to(&"Hit", {"duration": duration})

func _on_died(_context: DamageContext) -> void:
	state_machine.transition_to(&"Dead")
