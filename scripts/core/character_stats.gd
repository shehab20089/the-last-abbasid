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

@export_group("Defense")
@export var dodge_stamina_cost: float = 15.0
@export var dodge_speed: float = 9.0
@export var dodge_duration: float = 0.45
@export var dodge_iframes_start: float = 0.05
@export var dodge_iframes_end: float = 0.3
@export var block_move_speed_multiplier: float = 0.4
## Fresh block press opens this parry window; holding becomes normal block.
@export var parry_window_seconds: float = 0.16

@export_group("Reactions")
@export var hit_reaction_seconds: float = 0.35
@export var heavy_hit_reaction_seconds: float = 0.7
@export var guard_break_stagger_seconds: float = 1.4
@export var respawn_delay_seconds: float = 2.0
