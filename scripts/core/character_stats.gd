class_name CharacterStats
extends Resource
## Shared actor tuning data (GDD §22.7).
## Movement-only for M1; combat fields (health, stamina, poise) arrive in M2.

@export_group("Locomotion")
@export var move_speed: float = 5.0
@export var sprint_speed: float = 8.0
@export var acceleration: float = 16.0
@export var deceleration: float = 22.0
@export_range(1.0, 30.0) var rotation_speed: float = 12.0
## Stamina drained per second while sprinting (GDD §9.3).
@export var sprint_stamina_cost_per_second: float = 8.0
