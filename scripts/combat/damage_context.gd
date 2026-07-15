class_name DamageContext
extends RefCounted
## Payload describing one incoming strike (GDD §10.4: "the attacker provides
## an immutable damage payload for that strike").
## Built by the attacker (hitbox) once per swing and passed down the damage
## pipeline. Treat as immutable after creation. Grows with the AttackData
## work (guard damage, stagger damage, parryable flags).

var attacker: Node3D = null
## The attack this strike came from — gives the DamageReceiver access to
## guard damage, stagger, and can_be_blocked/parried flags (defense slice).
var attack: AttackData = null
var attack_id: StringName = &""
var damage: float = 0.0
## World-space direction of the strike (attacker -> defender), used later for
## block-angle checks (GDD §10.5 step 3).
var direction: Vector3 = Vector3.ZERO
