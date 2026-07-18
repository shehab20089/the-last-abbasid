extends SceneTree
## Dev check: reports baked horizontal root motion in the character's clips.
##
## Code owns displacement in this project (GDD §20.3: committed attacks use
## exported movement values, locomotion is code-driven). A clip that also
## translates the Hips bone fights that ownership — the mesh slides away
## during the clip and snaps back to the body when the clip ends. This script
## measures the Hips position track per clip so the assembly step can be
## verified rather than trusted.
##
## Run: godot --headless --path . -s tools/check_root_motion.gd

const MODEL_PATH: String = "res://assets/characters/c1_defender/c1_defender_rigged.glb"
## Track units are centimetre-scale here (the imported armature reports a
## 0.01 scale, and root_scale=2.0 from the .import is already folded into it —
## do not multiply the two). Net drift under this reads as in-place.
const TOLERANCE: float = 1.0

func _init() -> void:
	var scene: PackedScene = load(MODEL_PATH)
	if scene == null:
		printerr("check_root_motion: could not load %s" % MODEL_PATH)
		quit(1)
		return
	var root: Node = scene.instantiate()
	var players: Array[Node] = root.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		printerr("check_root_motion: no AnimationPlayer in the model.")
		quit(1)
		return
	var player: AnimationPlayer = players[0] as AnimationPlayer
	var names: PackedStringArray = player.get_animation_list()
	names.sort()
	var offenders: int = 0
	for clip_name: String in names:
		var animation: Animation = player.get_animation(clip_name)
		var measured: Dictionary = _measure(animation)
		var drift: float = measured["drift"]
		var sway: float = measured["sway"]
		var flag: String = "  ok" if drift <= TOLERANCE else "SLIDE"
		if drift > TOLERANCE:
			offenders += 1
		# Sway is reported, never judged: hip motion that returns to where it
		# started is authored animation, not a snap.
		print("%s %-16s net_drift=%.3f  (sway=%.3f)" % [flag, clip_name, drift, sway])
	print("check_root_motion: %d clip(s) with net horizontal drift." % offenders)
	root.free()
	quit(1 if offenders > 0 else 0)

## Horizontal drift (first key -> last key) and sway (max excursion) across
## EVERY position track, not just the Hips: a future re-export could place the
## translation on the armature or another root and must not slip through.
## Drift is what snaps the mesh back when a clip ends; sway is harmless.
func _measure(animation: Animation) -> Dictionary:
	var drift: float = 0.0
	var sway: float = 0.0
	for track: int in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_POSITION_3D:
			continue
		var key_count: int = animation.track_get_key_count(track)
		if key_count < 2:
			continue
		var first: Vector3 = animation.track_get_key_value(track, 0)
		var last: Vector3 = animation.track_get_key_value(track, key_count - 1)
		drift = maxf(drift, Vector2(last.x - first.x, last.z - first.z).length())
		for key: int in key_count:
			var value: Vector3 = animation.track_get_key_value(track, key)
			sway = maxf(sway, Vector2(value.x - first.x, value.z - first.z).length())
	return {"drift": drift, "sway": sway}
