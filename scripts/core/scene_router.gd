extends Node
## Autoload `SceneRouter` — scene transitions and checkpoint-aware player
## spawning (GDD §22.3). Fade/loading transitions arrive with later polish.

signal scene_change_started(scene_path: String)
signal scene_change_finished(scene_path: String)

func change_scene(scene_path: String, spawn_at_saved_checkpoint: bool = false) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("SceneRouter: scene not found: %s" % scene_path)
		return
	scene_change_started.emit(scene_path)
	var error: Error = get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("SceneRouter: change_scene_to_file failed for %s (error %d)" % [scene_path, error])
		return
	if spawn_at_saved_checkpoint:
		_spawn_player_at_saved_checkpoint.call_deferred()
	scene_change_finished.emit(scene_path)

## §25.3: the saved checkpoint ID restores the correct spawn. The loaded
## level's checkpoint node with the matching ID becomes the respawn point
## and the player is placed there.
func _spawn_player_at_saved_checkpoint() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if GameSession.checkpoint_id == &"":
		return
	for node: Node in get_tree().get_nodes_in_group(&"checkpoints"):
		var checkpoint: Checkpoint = node as Checkpoint
		if checkpoint == null or checkpoint.checkpoint_id != GameSession.checkpoint_id:
			continue
		var respawn: Transform3D = checkpoint.get_respawn_transform()
		GameSession.checkpoint_respawn_transform = respawn
		GameSession.has_respawn_point = true
		checkpoint.set_lit(true)
		var player: PlayerController = get_tree().get_first_node_in_group(&"player") as PlayerController
		if player != null:
			player.global_transform = respawn
			player.velocity = Vector3.ZERO
		return
	push_warning("SceneRouter: saved checkpoint '%s' not found in the loaded level." % GameSession.checkpoint_id)
