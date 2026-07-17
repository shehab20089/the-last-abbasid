class_name EnemyProfile
extends Resource
## Enemy tuning data (GDD §22.7 canonical fields, plus M3 extensions for the
## light soldier). Variants are new .tres files, not new code.

@export var display_name: String
@export var max_health: float = 100.0
@export var move_speed: float = 3.0
@export var acceleration: float = 12.0
@export var rotation_speed: float = 8.0
@export var sight_distance: float = 14.0
@export_range(0.0, 180.0) var field_of_view_degrees: float = 100.0
@export var preferred_distance: float = 2.0
@export var attack_set: AttackSet
@export var decision_cooldown: float = 0.25
@export var engagement_priority: float = 1.0

@export_group("M3 extensions")
@export var attack_range: float = 1.9
@export var attack_cooldown_seconds: float = 2.2
## How long the enemy keeps hunting after losing sight (GDD §12.2 memory).
@export var sight_memory_seconds: float = 3.5
@export var hit_stagger_seconds: float = 0.35
## Punish window after this enemy's attack is parried (GDD §10.2).
@export var parried_stagger_seconds: float = 1.6

@export_group("M4 extensions")
## Accumulated stagger damage needed before a hit reaction plays (§11.2
## armored soldiers have poise). 0 = staggers on every hit (light soldier).
@export var poise: float = 0.0
## Placeholder visual identity per §19.2 (cloth color grouping) until real
## models land.
@export var body_color: Color = Color(0.45, 0.47, 0.35)

@export_group("M5 extensions")
## Chance the primary attack chains into the secondary (§11.3 elite combo).
@export_range(0.0, 1.0) var combo_chance: float = 0.0
## Attacks through cooldown when the player heals within extended reach
## (§11.3: elites punish careless healing).
@export var punishes_healing: bool = false

@export_group("M6 boss extensions")
## Second combo family (§13.2 "two main combo families"). Null for the rank
## and file.
@export var attack_set_b: AttackSet
## Opener used beyond gap_close_range (§13.2 gap closer).
@export var gap_closer_attack: AttackData
## The one new attack phase two introduces (§13.3), chained as a finisher.
@export var phase_two_finisher: AttackData
## Health ratio at which phase two begins. 0 = single-phase enemy.
@export_range(0.0, 1.0) var phase_two_threshold: float = 0.0
## Max hits per commit, before and after the phase flip (§13.3 "longer
## combinations").
@export var combo_length: int = 2
@export var combo_length_phase_two: int = 3
## Guard meter while holding position (§13.2 strong guard). 0 = never
## guards. Blocked hits drain it by their guard damage; depletion staggers.
@export var guard_stamina: float = 0.0
@export var gap_close_range: float = 4.5

@export_group("M7 extensions")
## Imported character scene for this variant (M7 art swap, §19.2 — see
## docs/ART_ASSET_LIST.md integration contract). Null = the shared box
## mannequin. Applied through HumanoidRig.set_visual_scene at spawn.
@export var visual_scene: PackedScene
