class_name Hitbox
extends Area3D
## Attack contact detector (GDD §10.4, §22.6). Disabled by default; the
## combat state (later: animation event) arms it only during active frames
## via begin_attack/end_attack. One swing hits a target at most once.
## Friendly fire stays off through layer masks (§22.10): a player hitbox
## scans enemy hurtboxes only, and vice versa — configured per actor scene.

signal hit_confirmed(result: DamageResult, hurtbox: Hurtbox)

var _attack: AttackData = null
var _attacker: Node3D = null
var _armed: bool = false
var _hit_receiver_ids: Dictionary = {}

var is_active: bool:
	get:
		return _armed

func _ready() -> void:
	monitoring = false
	monitorable = false
	area_entered.connect(_on_area_entered)

## Arms the hitbox for one swing. `attacker` is the striking actor's root,
## used for hit direction and self-hit protection.
func begin_attack(attack: AttackData, attacker: Node3D) -> void:
	if attack == null:
		push_error("Hitbox.begin_attack: attack is null - refusing to arm (missing combat data).")
		return
	_attack = attack
	_attacker = attacker
	_armed = true
	_hit_receiver_ids.clear()
	# Deferred: begin/end may be reached from inside area signal chains
	# (e.g. an attack interrupted by an incoming hit); direct toggling of
	# `monitoring` during a physics flush is blocked by the engine.
	set_deferred("monitoring", true)

## Disables safely; must always be called when the active window ends.
## Logical disarm is immediate; the Area3D flag follows at end of frame.
func end_attack() -> void:
	_armed = false
	_attack = null
	_attacker = null
	_hit_receiver_ids.clear()
	set_deferred("monitoring", false)

func _on_area_entered(area: Area3D) -> void:
	if not _armed or _attack == null:
		return
	var hurtbox: Hurtbox = area as Hurtbox
	if hurtbox == null:
		return
	_try_hit(hurtbox)

func _try_hit(hurtbox: Hurtbox) -> void:
	if _attacker != null and _attacker.is_ancestor_of(hurtbox):
		return
	var receiver: DamageReceiver = hurtbox.get_receiver()
	if receiver == null:
		return
	var receiver_id: int = receiver.get_instance_id()
	if _hit_receiver_ids.has(receiver_id):
		return
	_hit_receiver_ids[receiver_id] = true
	var context: DamageContext = DamageContext.new()
	context.attacker = _attacker
	context.attack = _attack
	context.attack_id = _attack.attack_id
	context.damage = _attack.damage
	if _attacker != null:
		context.direction = (hurtbox.global_position - _attacker.global_position).normalized()
	var result: DamageResult = hurtbox.take_hit(context)
	if result != null:
		hit_confirmed.emit(result, hurtbox)
