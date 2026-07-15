class_name EnemyState
extends ActorState
## Base for enemy states: typed access to the EnemyController.

var enemy: EnemyController:
	get:
		return actor as EnemyController
