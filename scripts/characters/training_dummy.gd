class_name TrainingDummy
extends StaticBody3D
## Damageable practice target (M2). Shows health, flashes on hits, dies and
## respawns, and can optionally throw a slow, clearly telegraphed radial
## swipe so defense is practicable and testable. A parried swipe interrupts
## it and leaves it punishable (GDD §10.2 parry opening).

const LOCK_ON_GROUP: StringName = &"lock_on_targets"
const PLAYER_GROUP: StringName = &"player"
const FLASH_COLOR: Color = Color(1.0, 0.92, 0.85)
const DEAD_COLOR: Color = Color(0.35, 0.33, 0.32)
const TELEGRAPH_COLOR: Color = Color(0.95, 0.55, 0.15)
const STUNNED_COLOR: Color = Color(0.8, 0.75, 0.55)

const STATE_IDLE: int = 0
const STATE_TELEGRAPH: int = 1
const STATE_SWING: int = 2
const STATE_RECOVER: int = 3
const STATE_STUNNED: int = 4

@export var respawn_delay: float = 3.0

@export_group("Test attack")
@export var attacks_enabled: bool = false
@export var attack: AttackData
@export var attack_range: float = 2.4
@export var attack_interval: float = 3.0
@export var parried_stun_seconds: float = 1.5

@onready var health: HealthComponent = $Health

@onready var _mesh: MeshInstance3D = $Mesh
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _label: Label3D = $HealthLabel
@onready var _attack_hitbox: Hitbox = $AttackHitbox

var _material: StandardMaterial3D = null
var _base_color: Color = Color.WHITE
var _flash_tween: Tween = null
var _state: int = STATE_IDLE
var _cooldown: float = 1.0
var _phase_time: float = 0.0
var _player: Node3D = null

func _ready() -> void:
	# Instances share scene sub-resources; duplicate so each dummy tints alone.
	var shared: StandardMaterial3D = _mesh.get_surface_override_material(0) as StandardMaterial3D
	if shared != null:
		_material = shared.duplicate() as StandardMaterial3D
		_mesh.set_surface_override_material(0, _material)
		_base_color = _material.albedo_color
	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_attack_hitbox.hit_confirmed.connect(_on_attack_result)
	GameSession.enemy_reset_requested.connect(_on_reset_requested)
	if attacks_enabled and attack == null:
		push_error("TrainingDummy: attacks_enabled without an AttackData assigned (combat data).")
	_refresh_health_label()

## Checkpoint rest / player respawn resets dummies too (GDD §7.3, §14.4).
func _on_reset_requested() -> void:
	_state = STATE_IDLE
	_cooldown = 1.0
	_attack_hitbox.end_attack()
	if health.is_dead:
		_respawn()
	else:
		health.restore_full()
		_set_tint(_base_color)
		_refresh_health_label()

func _physics_process(delta: float) -> void:
	if not attacks_enabled or attack == null or health.is_dead:
		return
	match _state:
		STATE_IDLE:
			_cooldown -= delta
			if _cooldown <= 0.0 and _is_player_in_range():
				_state = STATE_TELEGRAPH
				_phase_time = attack.startup_time
				_set_tint(TELEGRAPH_COLOR)
				_label.text = "!"
		STATE_TELEGRAPH:
			_phase_time -= delta
			if _phase_time <= 0.0:
				_state = STATE_SWING
				_phase_time = attack.active_time
				_attack_hitbox.begin_attack(attack, self)
		STATE_SWING:
			_phase_time -= delta
			if _phase_time <= 0.0:
				_attack_hitbox.end_attack()
				_state = STATE_RECOVER
				_phase_time = attack.recovery_time
				_set_tint(_base_color)
				_refresh_health_label()
		STATE_RECOVER:
			_phase_time -= delta
			if _phase_time <= 0.0:
				_state = STATE_IDLE
				_cooldown = attack_interval
		STATE_STUNNED:
			_phase_time -= delta
			if _phase_time <= 0.0:
				_state = STATE_IDLE
				_cooldown = 1.0
				_set_tint(_base_color)
				_refresh_health_label()

func _is_player_in_range() -> bool:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if _player == null:
		return false
	return global_position.distance_to(_player.global_position) <= attack_range

## Attacker-side outcome of our own swing: a parry interrupts us (§10.2).
func _on_attack_result(result: DamageResult, _hurtbox_hit: Hurtbox) -> void:
	if result.was_parried:
		_attack_hitbox.end_attack()
		_state = STATE_STUNNED
		_phase_time = parried_stun_seconds
		_set_tint(STUNNED_COLOR)
		_label.text = "PARRIED"

func _on_health_changed(_current: float, _maximum: float) -> void:
	if _state == STATE_TELEGRAPH or _state == STATE_STUNNED:
		return  # keep the "!" / "PARRIED" readout during those beats
	_refresh_health_label()

func _refresh_health_label() -> void:
	if health.is_dead:
		_label.text = "DEAD"
	else:
		_label.text = "%d / %d" % [roundi(health.current_health), roundi(health.max_health)]

func _on_damaged(_result: DamageResult) -> void:
	if _material == null or health.is_dead:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_material.albedo_color = FLASH_COLOR
	_flash_tween = create_tween()
	_flash_tween.tween_property(_material, "albedo_color", _base_color, 0.2)

func _on_died(_context: DamageContext) -> void:
	remove_from_group(LOCK_ON_GROUP)
	_hurtbox.set_deferred("monitorable", false)
	_attack_hitbox.end_attack()
	_state = STATE_IDLE
	_cooldown = 1.0
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	if _material != null:
		_material.albedo_color = DEAD_COLOR
	_refresh_health_label()
	get_tree().create_timer(respawn_delay).timeout.connect(_respawn, CONNECT_ONE_SHOT)

func _respawn() -> void:
	if not is_inside_tree():
		return
	health.restore_full()
	add_to_group(LOCK_ON_GROUP)
	_hurtbox.set_deferred("monitorable", true)
	if _material != null:
		_material.albedo_color = _base_color

func _set_tint(color: Color) -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	if _material != null:
		_material.albedo_color = color
