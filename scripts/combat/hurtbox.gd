class_name Hurtbox
extends Area3D
## Damage-receiving area (GDD §10.4): detectable only — it never scans.
## Forwards incoming strikes to its actor's DamageReceiver. Layer setup per
## actor in the scene (§22.10): PlayerHurtbox layer 4 / EnemyHurtbox layer 5.

@export var receiver_path: NodePath

var _receiver: DamageReceiver = null

func _ready() -> void:
	monitoring = false
	monitorable = true
	_receiver = get_node_or_null(receiver_path) as DamageReceiver
	if _receiver == null:
		push_error("Hurtbox: receiver_path must point at a DamageReceiver.")

func get_receiver() -> DamageReceiver:
	return _receiver

func take_hit(context: DamageContext) -> DamageResult:
	if _receiver == null:
		return null
	return _receiver.receive_hit(context)
