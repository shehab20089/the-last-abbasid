class_name PlayerCombat
extends Node
## CombatController (GDD §22.4): owns the player's attack data, the weapon
## hitbox, placeholder swing feedback (blade visual), and hit stop (§10.6).
## The Attack state drives the timeline; this node owns data and effects.

const BLADE_ACTIVE_COLOR: Color = Color(1.0, 0.95, 0.72)
const HIT_STOP_TIME_SCALE: float = 0.05

@export var light_attack_1: AttackData
@export var light_attack_2: AttackData
@export var heavy_attack: AttackData
@export var weapon_hitbox_path: NodePath
@export var stamina_path: NodePath
@export var blade_path: NodePath

var weapon_hitbox: Hitbox = null

var _stamina: StaminaComponent = null
var _blade: MeshInstance3D = null
var _blade_material: StandardMaterial3D = null
var _blade_base_color: Color = Color.WHITE
var _light_chain: Array[AttackData] = []

func _ready() -> void:
	weapon_hitbox = get_node_or_null(weapon_hitbox_path) as Hitbox
	if weapon_hitbox == null:
		push_error("PlayerCombat: weapon_hitbox_path must point at a Hitbox.")
	else:
		weapon_hitbox.hit_confirmed.connect(_on_hit_confirmed)
	_stamina = get_node_or_null(stamina_path) as StaminaComponent
	if _stamina == null:
		push_error("PlayerCombat: stamina_path must point at a StaminaComponent.")
	_blade = get_node_or_null(blade_path) as MeshInstance3D
	if _blade == null:
		push_warning("PlayerCombat: blade_path not set; swing feedback disabled.")
	else:
		_blade_material = _blade.get_surface_override_material(0) as StandardMaterial3D
		if _blade_material != null:
			_blade_base_color = _blade_material.albedo_color
	if light_attack_1 == null:
		push_error("PlayerCombat: light_attack_1 AttackData is missing (combat data).")
	if heavy_attack == null:
		push_error("PlayerCombat: heavy_attack AttackData is missing (combat data).")
	for attack: AttackData in [light_attack_1, light_attack_2]:
		if attack != null:
			_light_chain.append(attack)

func get_light_attack(index: int) -> AttackData:
	if index < 0 or index >= _light_chain.size():
		return null
	return _light_chain[index]

func can_start(attack: AttackData) -> bool:
	return attack != null and _stamina != null and _stamina.can_afford(attack.stamina_cost)

func try_spend_for(attack: AttackData) -> bool:
	return _stamina != null and _stamina.try_spend(attack.stamina_cost)

func set_blade_visible(shown: bool) -> void:
	if _blade != null:
		_blade.visible = shown

func set_blade_active(active: bool) -> void:
	if _blade_material != null:
		_blade_material.albedo_color = BLADE_ACTIVE_COLOR if active else _blade_base_color

func _on_hit_confirmed(result: DamageResult, _hurtbox: Hurtbox) -> void:
	var attack: AttackData = result.context.attack if result.context != null else null
	if attack != null:
		apply_time_dip(attack.hit_stop_seconds)

## Global time-scale dip as placeholder hit stop (§10.6). Also used for the
## parry hit-pause (§10.2). Real implementation may move to per-animation
## pausing later; kept tiny and non-overlapping.
func apply_time_dip(seconds: float) -> void:
	if seconds <= 0.0 or Engine.time_scale < 1.0:
		return
	Engine.time_scale = HIT_STOP_TIME_SCALE
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0
