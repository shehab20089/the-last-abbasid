extends Node
## Autoload `SceneRouter` — scene transitions (GDD §22.3).
## Fade/loading transitions and checkpoint-aware player spawning arrive in later milestones.

signal scene_change_started(scene_path: String)
signal scene_change_finished(scene_path: String)

func change_scene(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("SceneRouter: scene not found: %s" % scene_path)
		return
	scene_change_started.emit(scene_path)
	var error: Error = get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("SceneRouter: change_scene_to_file failed for %s (error %d)" % [scene_path, error])
		return
	scene_change_finished.emit(scene_path)
