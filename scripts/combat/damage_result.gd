class_name DamageResult
extends RefCounted
## Outcome of one resolved strike, emitted for presentation systems
## (GDD §10.5 step 9, §22.6). Block/parry outcome flags arrive with the
## DamageReceiver work in M2.

var context: DamageContext = null
## Health actually removed (after clamping to remaining health).
var health_damage: float = 0.0
var was_lethal: bool = false
