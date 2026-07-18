class_name PlayerState
extends ActorState
## Base for player states: typed access to the PlayerController and the
## shared attack-request path used by every neutral state (Idle/Move/Sprint).

var player: PlayerController:
	get:
		return actor as PlayerController

## Starts an attack from neutral if the input matches and stamina allows.
## Returns true when a transition happened. Insufficient stamina means the
## action must not begin (GDD §9.3) — UI failure feedback is later polish.
func try_start_attack_from_input(event: InputEvent) -> bool:
	if event.is_action_pressed(&"attack_light"):
		return _request_attack(PlayerCombat.CHAIN_LIGHT)
	if event.is_action_pressed(&"attack_heavy"):
		return _request_attack(PlayerCombat.CHAIN_HEAVY)
	return false

## Opens a chain at its first link; the Attack state carries the chain
## identity so the follow-up listens to the matching button (§10.2).
func _request_attack(chain: StringName) -> bool:
	var attack: AttackData = player.combat.get_chain_attack(chain, 0)
	if not player.combat.can_start(attack):
		return false
	state_machine.transition_to(&"Attack", {"attack": attack, "chain": chain, "chain_index": 0})
	return true

func try_start_block_from_input(event: InputEvent) -> bool:
	if not event.is_action_pressed(&"block_parry"):
		return false
	state_machine.transition_to(&"Block")
	return true

## Heal from neutral states (GDD §9.4): needs a charge and missing health.
func try_start_heal_from_input(event: InputEvent) -> bool:
	if not event.is_action_pressed(&"heal"):
		return false
	if not player.healing.has_charge():
		return false
	if player.health.current_health >= player.health.max_health:
		return false
	state_machine.transition_to(&"Heal")
	return true

## Dodge from neutral states and out of Block (GDD §10.2). Direction follows
## movement input (camera-relative); with no input it is a backstep.
func try_start_dodge_from_input(event: InputEvent) -> bool:
	if not event.is_action_pressed(&"dodge"):
		return false
	if not player.stamina.can_afford(player.stats.dodge_stamina_cost):
		return false
	var direction: Vector3 = player.get_camera_relative_direction(player.get_move_input())
	if direction.length_squared() < 0.01:
		direction = Vector3.ZERO  # backstep — DodgeState resolves it, facing kept
	else:
		direction = direction.normalized()
	state_machine.transition_to(&"Dodge", {"direction": direction})
	return true
