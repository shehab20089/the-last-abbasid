class_name DamageResult
extends RefCounted
## Outcome of one resolved strike, emitted for presentation systems
## (GDD §10.5 step 9, §22.6). Block/parry outcome flags arrive with the
## DamageReceiver work in M2.

var context: DamageContext = null
## Health actually removed (after clamping to remaining health).
var health_damage: float = 0.0
var was_lethal: bool = false
## Defense outcomes (GDD §10.5 steps 4-6), set by the DamageReceiver.
var was_missed: bool = false
var was_parried: bool = false
var was_blocked: bool = false
## Stamina drained by guard damage while blocking.
var stamina_damage: float = 0.0
var caused_guard_break: bool = false
