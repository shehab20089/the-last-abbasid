class_name CaptainController
extends EnemyController
## The Captain (GDD §13): a disciplined human boss — dangerous through
## armor, timing, reach, and composure, never supernatural. Reuses the base
## enemy states; specializes the attack-selection seams (two combo families,
## a gap closer, §12.4 anti-repeat), holds a strong guard between
## commitments (DefenseComponent + a guard-stamina meter), and escalates
## below the phase threshold (§13.3): longer combinations, faster decisions,
## more aggressive gap closing, one new finisher. No health restore.

signal phase_changed(phase: int)

const GUARD_BREAK_STAGGER_SECONDS: float = 2.2
const PHASE_FLASH_COLOR: Color = Color(1.0, 0.9, 0.6)
const BLOCKED_FLASH_COLOR: Color = Color(0.72, 0.78, 0.9)

@onready var stamina: StaminaComponent = $Components/StaminaComponent
@onready var defense: DefenseComponent = $Components/DefenseComponent

var current_phase: int = 1

var _last_family_b: bool = false

func _ready() -> void:
	# Unique runtime copy: phase two retunes numbers without touching the
	# shared .tres (profiles are shared across instances).
	if profile != null:
		profile = profile.duplicate() as EnemyProfile
	super()
	stamina.max_stamina = profile.guard_stamina
	stamina.restore_full()
	defense.guard_broken.connect(_on_guard_broken)
	defense.blocked.connect(_on_guard_blocked)
	health.health_changed.connect(_on_health_ratio_changed)

func _physics_process(delta: float) -> void:
	super(delta)
	# Strong guard (§13.2): shield up whenever holding position in combat.
	# Attacks, staggers, death, and a depleted guard meter drop it — those
	# windows are the openings.
	var guarding: bool = not health.is_dead \
			and not stamina.is_depleted \
			and state_machine.get_current_state_name() == &"CombatPosition"
	defense.blocking = guarding
	rig.set_shield_visible(guarding)

## §13.2 openers: the gap closer beyond gap_close_range, otherwise one of
## two combo families with a recent-repeat penalty (§12.4).
func choose_attack(distance: float) -> AttackData:
	if profile.gap_closer_attack != null and distance > profile.gap_close_range:
		return profile.gap_closer_attack
	var pick_family_b: bool = randf() < 0.45
	if pick_family_b == _last_family_b:
		pick_family_b = randf() < 0.45
	_last_family_b = pick_family_b
	if pick_family_b and profile.attack_set_b != null:
		return profile.attack_set_b.get_primary()
	return profile.attack_set.get_primary() if profile.attack_set != null else null

## Family chains: A = slash -> follow-up (-> phase-two overhead finisher);
## the gap closer continues into family A; B = cleave -> breaker (the slow,
## high-guard-damage, non-parryable punisher, §13.2). Longer combinations
## exist only below the phase threshold (§13.3); every link telegraphs.
func next_combo_attack(current: AttackData, depth: int) -> AttackData:
	if current == null or depth >= _max_combo_length():
		return null
	if randf() >= profile.combo_chance:
		return null
	var set_a: AttackSet = profile.attack_set
	var set_b: AttackSet = profile.attack_set_b
	if set_b != null and current == set_b.get_primary():
		return set_b.secondary_attack
	if current == profile.gap_closer_attack \
			or (set_a != null and current == set_a.get_primary()):
		return set_a.secondary_attack if set_a != null else null
	if current_phase >= 2 and set_a != null and current == set_a.secondary_attack:
		return profile.phase_two_finisher
	return null

func _max_combo_length() -> int:
	return profile.combo_length_phase_two if current_phase >= 2 else profile.combo_length

## Guard break = the earned opening (§13.2: recoveries create openings).
func _on_guard_broken(_context: DamageContext) -> void:
	if health.is_dead:
		return
	defense.blocking = false
	state_machine.transition_to(&"Stagger", {"duration": GUARD_BREAK_STAGGER_SECONDS})

## Visible deny so the player understands why the hit did nothing (§17.4).
func _on_guard_blocked(_result: DamageResult) -> void:
	rig.flash(BLOCKED_FLASH_COLOR)

## §13.3 phase two: below the threshold the captain presses — no heal, no
## transformation, just discipline giving way to urgency.
func _on_health_ratio_changed(current: float, maximum: float) -> void:
	if current_phase >= 2 or maximum <= 0.0 or profile.phase_two_threshold <= 0.0:
		return
	if current / maximum > profile.phase_two_threshold:
		return
	current_phase = 2
	profile.decision_cooldown *= 0.7
	profile.attack_cooldown_seconds *= 0.75
	profile.combo_chance = minf(1.0, profile.combo_chance + 0.15)
	profile.gap_close_range = maxf(profile.attack_range + 0.8, profile.gap_close_range * 0.65)
	profile.move_speed += 0.4
	rig.flash(PHASE_FLASH_COLOR)
	phase_changed.emit(current_phase)
