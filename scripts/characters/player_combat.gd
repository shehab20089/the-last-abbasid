class_name PlayerCombat
extends Node
## CombatController (GDD §22.4): owns the player's attack data, the weapon
## hitbox, placeholder swing feedback (blade visual), and hit stop (§10.6).
## The Attack state drives the timeline; this node owns data and effects.

const HIT_STOP_TIME_SCALE: float = 0.05

## Chain identities. The Attack state carries one of these, and it selects
## both the array below AND the input that continues it — so a light press
## can never queue a heavy link, or the reverse.
const CHAIN_LIGHT: StringName = &"light"
const CHAIN_HEAVY: StringName = &"heavy"

## Ordered light chain; index 0 is the opener. The array's length IS the cap
## (GDD §10.2: "a short chain of two or three attacks"). All tuning lives in
## the .tres files, never here (§0.1(10)).
@export var light_chain: Array[AttackData] = []
## Ordered heavy chain. One element = a standalone heavy (§10.2 baseline).
@export var heavy_chain: Array[AttackData] = []
@export var weapon_hitbox_path: NodePath
@export var stamina_path: NodePath
@export var rig_path: NodePath

var weapon_hitbox: Hitbox = null

var _stamina: StaminaComponent = null
var _rig: HumanoidRig = null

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
	_validate_chain(light_chain, CHAIN_LIGHT)
	_validate_chain(heavy_chain, CHAIN_HEAVY)

## The link at `index` of `chain`, or null past the end (which ends the chain).
func get_chain_attack(chain: StringName, index: int) -> AttackData:
	var links: Array[AttackData]
	match chain:
		CHAIN_LIGHT:
			links = light_chain
		CHAIN_HEAVY:
			links = heavy_chain
		_:
			return null
	if index < 0 or index >= links.size():
		return null
	return links[index]

## The input action that continues a chain. Keeping the mapping here means
## the Attack state never hard-codes which button owns which chain.
static func chain_action(chain: StringName) -> StringName:
	match chain:
		CHAIN_LIGHT:
			return &"attack_light"
		CHAIN_HEAVY:
			return &"attack_heavy"
		_:
			return &""

## Boot-time validation, reported per index. A null link is NOT skipped:
## silently compacting it would shift link 2 into slot 0 and turn a
## half-assigned scene into a mystery instead of an error.
func _validate_chain(chain: Array[AttackData], chain_name: StringName) -> void:
	var action: StringName = chain_action(chain_name)
	if action == &"" or not InputMap.has_action(action):
		push_error("PlayerCombat: %s chain has no valid input action." % chain_name)
	if chain.is_empty():
		push_error("PlayerCombat: %s_chain is empty (combat data)." % chain_name)
		return
	for index: int in chain.size():
		if chain[index] == null:
			push_error("PlayerCombat: %s_chain[%d] is null (combat data)." % [chain_name, index])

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
