extends PlayerState
## Shield up (GDD §10.2): a fresh press opens a short parry window; holding
## past the window is a normal block. Guard impacts drain stamina inside the
## DamageReceiver; a guard break is routed to Stagger by the controller.
## Movement while blocking is a slow strafe.

var _parry_time_left: float = 0.0

func enter(_message: Dictionary = {}) -> void:
	player.defense.blocking = true
	player.defense.parry_window = true
	_parry_time_left = player.stats.parry_window_seconds
	player.set_shield_visible(true)
	player.rig.play_action(&"block_pose")

func exit() -> void:
	player.defense.blocking = false
	player.defense.parry_window = false
	player.set_shield_visible(false)
	player.rig.clear_action()

func physics_update(delta: float) -> void:
	if _parry_time_left > 0.0:
		_parry_time_left -= delta
		if _parry_time_left <= 0.0:
			player.defense.parry_window = false
	if not Input.is_action_pressed(&"block_parry"):
		state_machine.transition_to(&"Idle")
		return
	var move_input: Vector2 = player.get_move_input()
	if move_input == Vector2.ZERO:
		player.decelerate(delta)
	else:
		var block_speed: float = player.stats.move_speed * player.stats.block_move_speed_multiplier
		player.move_with_input(move_input, block_speed, delta)
	player.rotate_toward_focus(delta)
	# Guard strafe: swap the held pose for the block-walk loop while moving
	# (falls back to the static pose until the visual ships block_walk).
	var desired: StringName = &"block_pose"
	if move_input != Vector2.ZERO:
		desired = player.rig.best_clip(&"block_walk", &"block_pose")
	if player.rig.get_current_clip() != desired:
		player.rig.play_action(desired)

func handle_input(event: InputEvent) -> void:
	if try_start_dodge_from_input(event):
		return
