extends SceneTree
func _init() -> void:
	var packed: PackedScene = load("res://assets/characters/c1_defender/c1_defender_rigged.glb")
	var scene: Node = packed.instantiate()
	var ap: AnimationPlayer = scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for lib_name in ap.get_animation_library_list():
		var lib: AnimationLibrary = ap.get_animation_library(lib_name)
		for clip in lib.get_animation_list():
			var a: Animation = lib.get_animation(clip)
			print("CLIP '%s' len=%.2f tracks=%d" % [clip, a.length, a.get_track_count()])
	quit(0)
