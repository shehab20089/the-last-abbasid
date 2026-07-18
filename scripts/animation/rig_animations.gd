class_name RigAnimations
extends RefCounted
## Builds the placeholder clip library for HumanoidRig in code (GDD §28
## mitigation: placeholder animations early; §20.2 move list, reduced).
## Track paths are relative to the rig root. Real authored animations
## replace this wholesale when character assets land (M7) — gameplay code
## only talks to the HumanoidRig API, so nothing else changes.

## The clip names every character visual must provide (§20.2 reduced move
## list). HumanoidRig warns at swap time when an imported scene lacks any;
## missing clips degrade cosmetically (gameplay timing lives in data).
const CANONICAL_CLIPS: Array[StringName] = [
	&"idle", &"walk", &"swing", &"heavy_swing", &"block_pose",
	&"dodge_roll", &"flinch", &"heal_drink", &"death_fall",
]

## Variety clips a visual MAY provide (combo second hit, heavy variant,
## directional dodges, guard walk, sprint cycle). Missing ones fall back to
## their canonical counterpart silently — no warning, gameplay unchanged.
const OPTIONAL_CLIPS: Array[StringName] = [
	&"run", &"swing_2", &"swing_3", &"heavy_swing_2", &"dodge_back",
	&"dodge_left", &"dodge_right", &"block_walk",
]

static func build_library() -> AnimationLibrary:
	var library: AnimationLibrary = AnimationLibrary.new()
	library.add_animation(&"idle", _idle())
	library.add_animation(&"walk", _walk())
	library.add_animation(&"swing", _swing())
	library.add_animation(&"heavy_swing", _heavy_swing())
	library.add_animation(&"block_pose", _block_pose())
	library.add_animation(&"dodge_roll", _dodge_roll())
	library.add_animation(&"flinch", _flinch())
	library.add_animation(&"heal_drink", _heal_drink())
	library.add_animation(&"death_fall", _death_fall())
	return library

static func _track(animation: Animation, path: String, keys: Array) -> void:
	## keys: [[time, value], ...]
	var index: int = animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(index, NodePath(path))
	for key: Array in keys:
		animation.track_insert_key(index, float(key[0]), key[1])

static func _idle() -> Animation:
	var animation: Animation = Animation.new()
	animation.length = 2.4
	animation.loop_mode = Animation.LOOP_LINEAR
	_track(animation, "Hips:position", [
		[0.0, Vector3(0, 1.0, 0)], [1.2, Vector3(0, 1.015, 0)], [2.4, Vector3(0, 1.0, 0)],
	])
	_track(animation, "Hips/Torso:rotation", [
		[0.0, Vector3(0.02, 0, 0)], [1.2, Vector3(-0.02, 0, 0)], [2.4, Vector3(0.02, 0, 0)],
	])
	_track(animation, "Hips/Torso/ShoulderR:rotation", [
		[0.0, Vector3(0.06, 0, 0)], [1.2, Vector3(0.1, 0, 0)], [2.4, Vector3(0.06, 0, 0)],
	])
	_track(animation, "Hips/Torso/ShoulderL:rotation", [
		[0.0, Vector3(0.06, 0, 0)], [1.2, Vector3(0.1, 0, 0)], [2.4, Vector3(0.06, 0, 0)],
	])
	_track(animation, "Hips/HipL:rotation", [[0.0, Vector3.ZERO]])
	_track(animation, "Hips/HipR:rotation", [[0.0, Vector3.ZERO]])
	return animation

static func _walk() -> Animation:
	var animation: Animation = Animation.new()
	animation.length = 0.8
	animation.loop_mode = Animation.LOOP_LINEAR
	_track(animation, "Hips/HipL:rotation", [
		[0.0, Vector3(0.55, 0, 0)], [0.4, Vector3(-0.55, 0, 0)], [0.8, Vector3(0.55, 0, 0)],
	])
	_track(animation, "Hips/HipR:rotation", [
		[0.0, Vector3(-0.55, 0, 0)], [0.4, Vector3(0.55, 0, 0)], [0.8, Vector3(-0.55, 0, 0)],
	])
	_track(animation, "Hips/Torso/ShoulderL:rotation", [
		[0.0, Vector3(-0.35, 0, 0)], [0.4, Vector3(0.35, 0, 0)], [0.8, Vector3(-0.35, 0, 0)],
	])
	_track(animation, "Hips/Torso/ShoulderR:rotation", [
		[0.0, Vector3(0.35, 0, 0)], [0.4, Vector3(-0.35, 0, 0)], [0.8, Vector3(0.35, 0, 0)],
	])
	_track(animation, "Hips:position", [
		[0.0, Vector3(0, 1.0, 0)], [0.2, Vector3(0, 1.03, 0)], [0.4, Vector3(0, 1.0, 0)],
		[0.6, Vector3(0, 1.03, 0)], [0.8, Vector3(0, 1.0, 0)],
	])
	_track(animation, "Hips/Torso:rotation", [[0.0, Vector3(0.06, 0, 0)]])
	return animation

## One-handed cut. The clip's phase layout mirrors AttackData proportions
## (windup ~40%, strike, settle) and is time-scaled to the attack's real
## startup+active+recovery, so what you see matches the data (§20.4 note:
## data is the timing source of truth at placeholder stage).
static func _swing() -> Animation:
	var animation: Animation = Animation.new()
	animation.length = 0.75
	_track(animation, "Hips/Torso/ShoulderR:rotation", [
		[0.0, Vector3(-0.4, 0, 0)], [0.25, Vector3(-2.3, 0, 0.15)],
		[0.4, Vector3(0.7, 0, -0.1)], [0.75, Vector3(-0.1, 0, 0)],
	])
	_track(animation, "Hips/Torso:rotation", [
		[0.0, Vector3(0.05, 0, 0)], [0.25, Vector3(0.02, 0.35, 0)],
		[0.42, Vector3(0.12, -0.3, 0)], [0.75, Vector3(0.05, 0, 0)],
	])
	return animation

static func _heavy_swing() -> Animation:
	var animation: Animation = Animation.new()
	animation.length = 1.25
	_track(animation, "Hips/Torso/ShoulderR:rotation", [
		[0.0, Vector3(-0.4, 0, 0)], [0.45, Vector3(-2.7, 0, 0.2)], [0.6, Vector3(-2.7, 0, 0.2)],
		[0.78, Vector3(0.9, 0, -0.15)], [1.25, Vector3(-0.1, 0, 0)],
	])
	_track(animation, "Hips/Torso/ShoulderL:rotation", [
		[0.0, Vector3(0.06, 0, 0)], [0.45, Vector3(-2.4, 0, -0.2)], [0.6, Vector3(-2.4, 0, -0.2)],
		[0.78, Vector3(0.7, 0, 0.1)], [1.25, Vector3(0.06, 0, 0)],
	])
	_track(animation, "Hips/Torso:rotation", [
		[0.0, Vector3(0.05, 0, 0)], [0.5, Vector3(-0.12, 0.15, 0)],
		[0.8, Vector3(0.22, -0.2, 0)], [1.25, Vector3(0.05, 0, 0)],
	])
	return animation

static func _block_pose() -> Animation:
	var animation: Animation = Animation.new()
	animation.length = 0.5
	animation.loop_mode = Animation.LOOP_LINEAR
	_track(animation, "Hips/Torso/ShoulderL:rotation", [
		[0.0, Vector3(-1.35, 0, -0.5)], [0.5, Vector3(-1.35, 0, -0.5)],
	])
	_track(animation, "Hips/Torso:rotation", [
		[0.0, Vector3(0.1, 0.18, 0)], [0.5, Vector3(0.1, 0.18, 0)],
	])
	return animation

static func _dodge_roll() -> Animation:
	var animation: Animation = Animation.new()
	animation.length = 0.45
	_track(animation, "Hips/Torso:rotation", [
		[0.0, Vector3(0.05, 0, 0)], [0.16, Vector3(0.95, 0, 0)],
		[0.34, Vector3(0.6, 0, 0)], [0.45, Vector3(0.05, 0, 0)],
	])
	_track(animation, "Hips:position", [
		[0.0, Vector3(0, 1.0, 0)], [0.2, Vector3(0, 0.8, 0)], [0.45, Vector3(0, 1.0, 0)],
	])
	return animation

static func _flinch() -> Animation:
	var animation: Animation = Animation.new()
	animation.length = 0.35
	_track(animation, "Hips/Torso:rotation", [
		[0.0, Vector3(-0.38, 0, 0.05)], [0.35, Vector3(0.03, 0, 0)],
	])
	_track(animation, "Hips:position", [
		[0.0, Vector3(0, 0.96, 0)], [0.35, Vector3(0, 1.0, 0)],
	])
	return animation

static func _heal_drink() -> Animation:
	var animation: Animation = Animation.new()
	animation.length = 1.1
	_track(animation, "Hips/Torso/ShoulderL:rotation", [
		[0.0, Vector3(0.06, 0, 0)], [0.3, Vector3(-2.1, 0, -0.25)],
		[0.85, Vector3(-2.1, 0, -0.25)], [1.1, Vector3(0.06, 0, 0)],
	])
	_track(animation, "Hips/Torso/Neck:rotation", [
		[0.0, Vector3.ZERO], [0.5, Vector3(-0.3, 0, 0)], [0.9, Vector3(-0.3, 0, 0)], [1.1, Vector3.ZERO],
	])
	return animation

static func _death_fall() -> Animation:
	var animation: Animation = Animation.new()
	animation.length = 0.9
	_track(animation, "Hips:rotation", [
		[0.0, Vector3.ZERO], [0.55, Vector3(-1.35, 0, 0.12)], [0.9, Vector3(-1.45, 0, 0.12)],
	])
	_track(animation, "Hips:position", [
		[0.0, Vector3(0, 1.0, 0)], [0.55, Vector3(0, 0.42, 0)], [0.9, Vector3(0, 0.32, 0)],
	])
	_track(animation, "Hips/Torso/ShoulderR:rotation", [
		[0.0, Vector3(0, 0, 0)], [0.6, Vector3(-0.6, 0, 0.9)],
	])
	_track(animation, "Hips/Torso/ShoulderL:rotation", [
		[0.0, Vector3(0, 0, 0)], [0.6, Vector3(-0.5, 0, -0.9)],
	])
	return animation
