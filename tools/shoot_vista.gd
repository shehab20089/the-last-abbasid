extends SceneTree
## Dev-only: boots the district and photographs the background city skyline
## from a few fixed angles, so the vista can be judged without playing to each
## corner. Writes PNGs next to the project.
##
## Run WITHOUT --headless (it needs a real swapchain to capture):
##   <GODOT> --path . --script res://tools/shoot_vista.gd
## Not shipped.

const LEVEL: String = "res://scenes/levels/chapter_01/district.tscn"
const OUT_DIR: String = "D:/personal/the-last-abbasid/docs/vista_shots"
const SETTLE_FRAMES: int = 45
const HOLD_FRAMES: int = 6

## Player-eye-ish viewpoints looking outward at each quarter.
const SHOTS: Array[Dictionary] = [
	{"name": "north_skyline", "pos": Vector3(10.0, 6.0, -30.0), "look": Vector3(8.0, 14.0, -95.0)},
	{"name": "south_gate", "pos": Vector3(10.0, 6.0, 10.0), "look": Vector3(10.0, 10.0, 58.0)},
	{"name": "east_quarter", "pos": Vector3(20.0, 7.0, -10.0), "look": Vector3(95.0, 10.0, -10.0)},
	{"name": "west_market", "pos": Vector3(0.0, 7.0, 2.0), "look": Vector3(-62.0, 10.0, 5.0)},
]

var _frames: int = 0
var _index: int = 0
var _cam: Camera3D = null


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var packed: PackedScene = load(LEVEL) as PackedScene
	root.add_child(packed.instantiate())
	_cam = Camera3D.new()
	_cam.far = 900.0
	_cam.fov = 68.0
	root.add_child(_cam)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < SETTLE_FRAMES:
		return false

	# Claim the view only after the level's own camera rig has readied, AND
	# actively demote its camera — setting ours current is not enough, the rig
	# re-asserts itself and every shot came out as the player's back.
	for cam: Node in root.find_children("*", "Camera3D", true, false):
		if cam != _cam:
			(cam as Camera3D).current = false

	var shot: Dictionary = SHOTS[_index]
	_cam.global_position = shot["pos"]
	_cam.look_at(shot["look"], Vector3.UP)
	_cam.current = true

	if (_frames - SETTLE_FRAMES) % HOLD_FRAMES != 0:
		return false

	var img: Image = root.get_texture().get_image()
	var path: String = "%s/%s.png" % [OUT_DIR, shot["name"]]
	img.save_png(path)
	print("SHOT %s -> %s" % [shot["name"], path])
	_index += 1
	if _index >= SHOTS.size():
		print("shoot_vista: %d shot(s) written." % SHOTS.size())
		return true
	return false
