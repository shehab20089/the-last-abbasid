extends Node
## Guards the root-motion contract on the shipped character asset (GDD §20.3:
## locomotion is code-driven, committed attacks use exported movement values,
## and imported root motion must never fight script velocity).
##
## A clip that carries NET horizontal drift makes the mesh travel away from the
## body and snap back when the clip ends. The Mixamo sources all ship with that
## translation baked onto the Hips, so the Blender assembly subtracts it; this
## test fails if a future re-export forgets to.
##
## Sway (hip motion that returns to where it started) is deliberately NOT
## judged — that is authored animation, not drift.

const MODEL_PATH: String = "res://assets/characters/c1_defender/c1_defender_rigged.glb"
## Track units are centimetre-scale on this rig, so this is ~1 cm of net travel.
const DRIFT_TOLERANCE: float = 1.0

var _failures: int = 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene: PackedScene = load(MODEL_PATH)
	_check(scene != null, "character model loads")
	if scene == null:
		_finish()
		return
	var root: Node = scene.instantiate()
	add_child(root)
	var found: Array[Node] = root.find_children("*", "AnimationPlayer", true, false)
	_check(not found.is_empty(), "model ships an AnimationPlayer")
	if found.is_empty():
		_finish()
		return

	var player: AnimationPlayer = found[0] as AnimationPlayer
	var clips: PackedStringArray = player.get_animation_list()
	_check(clips.size() > 0, "model ships clips")
	var drifting: PackedStringArray = PackedStringArray()
	for clip_name: String in clips:
		if _net_drift(player.get_animation(clip_name)) > DRIFT_TOLERANCE:
			drifting.append(clip_name)
	_check(drifting.is_empty(),
			"no clip carries net horizontal root motion (offenders: %s)"
			% ("none" if drifting.is_empty() else ", ".join(drifting)))
	_finish()

## Largest first-key-to-last-key horizontal displacement across every position
## track — not just the Hips, so a re-export that moves the translation onto
## another node cannot slip through.
func _net_drift(animation: Animation) -> float:
	var worst: float = 0.0
	for track: int in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_POSITION_3D:
			continue
		var key_count: int = animation.track_get_key_count(track)
		if key_count < 2:
			continue
		var first: Vector3 = animation.track_get_key_value(track, 0)
		var last: Vector3 = animation.track_get_key_value(track, key_count - 1)
		worst = maxf(worst, Vector2(last.x - first.x, last.z - first.z).length())
	return worst

func _finish() -> void:
	print("Root motion test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
