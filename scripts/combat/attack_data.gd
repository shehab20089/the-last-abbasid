class_name AttackData
extends Resource
## One attack's gameplay values (GDD §10.3 — fields are the canonical set).
## Animation owns presentation and precise timing events; this Resource owns
## the rules and numbers. Instances live under data/attacks/.

@export var attack_id: StringName
@export var damage: float = 10.0
@export var stamina_cost: float = 10.0
@export var guard_damage: float = 10.0
@export var stagger_damage: float = 5.0
@export var startup_time: float = 0.2
@export var active_time: float = 0.15
@export var recovery_time: float = 0.35
@export var can_be_blocked: bool = true
@export var can_be_parried: bool = true
@export var causes_heavy_hit_reaction: bool = false
@export var forward_motion: float = 0.0
@export var hit_stop_seconds: float = 0.04
## Presentation only (§22.9): the rig clip this attack plays. Empty = the
## weight default (swing / heavy_swing); a missing clip falls back to it.
@export var animation_clip: StringName = &""
## Combo window (§10.1, §10.2). False: the follow-up may be queued from the
## active frames onward, which keeps light chains fluid. True: it may only be
## queued once the active frames have resolved, so a heavy must be committed
## and watched before the chain continues — mashing through it is ignored.
@export var chain_queue_recovery_only: bool = false
