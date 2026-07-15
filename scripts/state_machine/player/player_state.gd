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
		return _request_attack(player.combat.get_light_attack(0), 0)
	if event.is_action_pressed(&"attack_heavy"):
		return _request_attack(player.combat.heavy_attack, -1)
	return false

func _request_attack(attack: AttackData, chain_index: int) -> bool:
	if not player.combat.can_start(attack):
		return false
	state_machine.transition_to(&"Attack", {"attack": attack, "chain_index": chain_index})
	return true
