class_name PlayerCombat
extends Node
## CombatController (GDD §22.4): owns the player's attack data, the weapon
## hitbox, placeholder swing feedback (blade visual), and hit stop (§10.6).
## The Attack state drives the timeline; this node owns data and effects.

const HIT_STOP_TIME_SCALE: float = 0.05

@export var light_attack_1: AttackData
@export var light_attack_2: AttackData
@export var heavy_attack: AttackData
@export var weapon_hitbox_path: NodePath
@export var stamina_path: NodePath
@export var rig_path: NodePath

var weapon_hitbox: Hitbox = null

var _stamina: StaminaComponent = null
var _rig: HumanoidRig = null
var _light_chain: Array[AttackData] = []
## Starts true so the flip in next_heavy_clip() leads with the canonical
## overhead — the variant is the SECOND heavy's look, not the first's.
var _heavy_variant: bool = true

func _ready() -> void:
	weapon_hitbox = get_node_or_null(weapon_hitbox_path) as Hitbox
	if weapon_hitbox == null:
		push_error("PlayerCombat: weapon_hitbox_path must point at a Hitbox.")
	else:
		weapon_hitbox.hit_confirmed.connect(_on_hit_confirmed)
	_stamina = get_node_or_null(stamina_path) as StaminaComponent
	if _stamina == null:
		push_error("PlayerCombat: stamina_path must point at a StaminaComponent.")
	_rig = get_node_or_null(rig_path) as HumanoidRig
	if _rig == null:
		push_warning("PlayerCombat: rig_path not set; swing feedback disabled.")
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

## Alternates the heavy's clip between visits (presentation only, §22.9);
## without the variant clip every heavy stays the canonical overhead.
func next_heavy_clip() -> StringName:
	_heavy_variant = not _heavy_variant
	if _heavy_variant and _rig != null:
		return _rig.best_clip(&"heavy_swing_2", &"heavy_swing")
	return &"heavy_swing"

func can_start(attack: AttackData) -> bool:
	return attack != null and _stamina != null and _stamina.can_afford(attack.stamina_cost)

func try_spend_for(attack: AttackData) -> bool:
	return _stamina != null and _stamina.try_spend(attack.stamina_cost)

func set_blade_visible(shown: bool) -> void:
	if _rig != null:
		_rig.set_blade_visible(shown)

func set_blade_active(active: bool) -> void:
	if _rig != null:
		_rig.set_blade_active(active)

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
