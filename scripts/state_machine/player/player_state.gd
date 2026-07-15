class_name PlayerState
extends ActorState
## Base for player states: typed access to the PlayerController.

var player: PlayerController:
	get:
		return actor as PlayerController
