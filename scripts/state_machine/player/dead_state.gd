extends PlayerState
## Death and sandbox respawn. Health prevents duplicate deaths (GDD §9.2);
## the checkpoint-based failure loop (GDD §7.3) arrives in M4 — until then
## the player respawns at the arena spawn point after a short delay.

var _time_left: float = 0.0

func enter(_message: Dictionary = {}) -> void:
	_time_left = player.stats.respawn_delay_seconds
	player.defense.reset_flags()
	player.targeting.clear_target()
	player.set_shield_visible(false)
	# Spread the fall over most of the respawn delay so the real death clip
	# (a two-stage collapse) reads at near-natural speed instead of 4x.
	player.rig.play_action(&"death_fall", minf(1.9, player.stats.respawn_delay_seconds - 0.1), true)

func physics_update(delta: float) -> void:
	player.decelerate(delta)
	_time_left -= delta
	if _time_left <= 0.0:
		player.respawn()
		state_machine.transition_to(&"Idle")
