class_name AttackSet
extends Resource
## A character's available attacks (GDD §22.7). Explicit slots rather than a
## typed array for scene-serialization robustness; grows per enemy variant.

@export var primary_attack: AttackData
@export var secondary_attack: AttackData

func get_primary() -> AttackData:
	return primary_attack

func has_secondary() -> bool:
	return secondary_attack != null
