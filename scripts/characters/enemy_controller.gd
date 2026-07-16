class_name EnemyController
extends CharacterBody3D
## Enemy actor foundation (GDD §22.5). All variants share this controller
## and change behavior through EnemyProfile resources and their attack sets.
## The child StateMachine (Guard/Chase/CombatPosition/Attack/Stagger/Dead/
## ReturnToPost, §12.1) drives it; this class owns movement, navigation,
## perception wiring, and reaction routing.

const DAMAGE_FLASH_COLOR: Color = Color(1.0, 0.5, 0.4)
const TELEGRAPH_COLOR: Color = Color(0.95, 0.55, 0.15)
const DEAD_COLOR: Color = Color(0.35, 0.33, 0.32)
const CORPSE_SECONDS: float = 4.0

@export var profile: EnemyProfile
@export var show_debug_label: bool = true

@onready var state_machine: ActorStateMachine = $StateMachine
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var perception: PerceptionComponent = $Perception
@onready var health: HealthComponent = $Components/HealthComponent
@onready var receiver: DamageReceiver = $Components/DamageReceiver
@onready var engagement: EngagementComponent = $Components/EngagementComponent
@onready var weapon_hitbox: Hitbox = $WeaponHitbox
@onready var _hurtbox: Hurtbox = $Hurtboxes/BodyHurtbox
@onready var _mesh: MeshInstance3D = $VisualRoot/CharacterModel
@onready var _blade: MeshInstance3D = $VisualRoot/Blade
@onready var _debug_label: Label3D = $StateLabel

var home_position: Vector3

var _material: StandardMaterial3D = null
var _base_color: Color = Color.WHITE
var _flash_tween: Tween = null
var _attack_cooldown_left: float = 0.0
var _poise_damage: float = 0.0
var _player: PlayerController = null
var _last_nav_target: Vector3 = Vector3(1e9, 0.0, 0.0)

func _ready() -> void:
	if profile == null:
		push_error("EnemyController: 'profile' EnemyProfile resource is required; using defaults.")
		profile = EnemyProfile.new()
	if profile.attack_set == null or profile.attack_set.get_primary() == null:
		push_error("EnemyController '%s': profile has no primary attack (combat data)." % name)
	health.max_health = profile.max_health
	health.restore_full()
	perception.configure(profile.sight_distance, profile.field_of_view_degrees, profile.sight_memory_seconds)
	nav_agent.radius = 0.5
	# Waypoint threshold must exceed the navmesh height quantization (baked
	# polygons sit up to ~0.5 above the floor), or the agent never consumes
	# a waypoint located directly above its feet and stands still forever.
	nav_agent.path_desired_distance = 1.0
	nav_agent.target_desired_distance = 0.6
	var shared: StandardMaterial3D = _mesh.get_surface_override_material(0) as StandardMaterial3D
	if shared != null:
		_material = shared.duplicate() as StandardMaterial3D
		_mesh.set_surface_override_material(0, _material)
		_material.albedo_color = profile.body_color
		_base_color = profile.body_color
	receiver.hit_received.connect(_on_hit_received)
	health.died.connect(_on_died)
	weapon_hitbox.hit_confirmed.connect(_on_own_attack_result)
	home_position = global_position
	_debug_label.visible = show_debug_label
	state_machine.setup(self)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if _attack_cooldown_left > 0.0:
		_attack_cooldown_left -= delta
	state_machine.physics_update(delta)
	move_and_slide()
	if show_debug_label:
		_debug_label.text = String(state_machine.get_current_state_name())

# --- Player awareness -------------------------------------------------------

func get_player() -> PlayerController:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as PlayerController
	return _player

func is_player_gone() -> bool:
	var player: PlayerController = get_player()
	return player == null or player.health.is_dead

func distance_to_player() -> float:
	var player: PlayerController = get_player()
	if player == null:
		return 1e9
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0.0
	return offset.length()

# --- Movement ---------------------------------------------------------------

## Nav-agent-driven movement (GDD §12.3). Re-paths only when the target moved
## meaningfully, so the agent does not jitter around a moving player.
func navigate_toward(target_point: Vector3, speed: float, delta: float) -> void:
	if _last_nav_target.distance_to(target_point) > 0.8:
		_last_nav_target = target_point
		nav_agent.target_position = target_point
	if nav_agent.is_navigation_finished():
		decelerate(delta)
		return
	var next_position: Vector3 = nav_agent.get_next_path_position()
	var direction: Vector3 = next_position - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		decelerate(delta)
		return
	direction = direction.normalized()
	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(direction * speed, profile.acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	face_point(global_position + direction, delta)

func decelerate(delta: float) -> void:
	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(Vector3.ZERO, profile.acceleration * 1.4 * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

func face_point(point: Vector3, delta: float) -> void:
	var to_point: Vector3 = point - global_position
	to_point.y = 0.0
	if to_point.length_squared() < 0.001:
		return
	var target_yaw: float = atan2(-to_point.x, -to_point.z)
	var turn_weight: float = 1.0 - exp(-profile.rotation_speed * delta)
	rotation.y = lerp_angle(rotation.y, target_yaw, turn_weight)

func apply_attack_motion(attack: AttackData) -> void:
	if attack == null or attack.forward_motion <= 0.0:
		return
	var facing: Vector3 = -global_transform.basis.z
	velocity.x = facing.x * attack.forward_motion
	velocity.z = facing.z * attack.forward_motion

# --- Combat helpers ---------------------------------------------------------

func attack_ready() -> bool:
	return _attack_cooldown_left <= 0.0

func reset_attack_cooldown() -> void:
	_attack_cooldown_left = profile.attack_cooldown_seconds

func set_telegraph(active: bool) -> void:
	if _material != null:
		_kill_flash()
		_material.albedo_color = TELEGRAPH_COLOR if active else _base_color

func set_blade_visible(shown: bool) -> void:
	if _blade != null:
		_blade.visible = shown

# --- Reactions (GDD §10.5 step 8) -------------------------------------------

func reset_poise() -> void:
	_poise_damage = 0.0

func _on_hit_received(result: DamageResult) -> void:
	if health.is_dead:
		return
	if result.health_damage > 0.0:
		_flash(DAMAGE_FLASH_COLOR)
		perception.alert()
		# Poise (§11.2): armored enemies shrug off light pressure; heavy
		# stagger damage breaks through immediately.
		var stagger_damage: float = 999.0
		if result.context != null and result.context.attack != null:
			stagger_damage = result.context.attack.stagger_damage
		_poise_damage += stagger_damage
		if _poise_damage >= profile.poise:
			_poise_damage = 0.0
			state_machine.transition_to(&"Stagger", {"duration": profile.hit_stagger_seconds})

## Attacker-side outcome: our swing got parried -> long punish stagger (§10.2).
func _on_own_attack_result(result: DamageResult, _hurtbox_hit: Hurtbox) -> void:
	if result.was_parried and not health.is_dead:
		state_machine.transition_to(&"Stagger", {"duration": profile.parried_stagger_seconds})

func _on_died(_context: DamageContext) -> void:
	remove_from_group(&"lock_on_targets")
	remove_from_group(&"enemies")
	engagement.release()
	_hurtbox.set_deferred("monitorable", false)
	set_deferred("collision_layer", 0)
	weapon_hitbox.end_attack()
	_kill_flash()
	if _material != null:
		_material.albedo_color = DEAD_COLOR
	state_machine.transition_to(&"Dead")

func _flash(color: Color) -> void:
	if _material == null:
		return
	_kill_flash()
	_material.albedo_color = color
	_flash_tween = create_tween()
	_flash_tween.tween_property(_material, "albedo_color", _base_color, 0.2)

func _kill_flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
