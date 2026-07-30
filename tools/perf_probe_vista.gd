extends SceneTree
## Dev-only: measures the district's frame cost with the background city vista
## shown vs hidden, so the skyline's real price is a number rather than a guess.
##
## Run WITHOUT --headless (headless does no rendering, so FPS is meaningless):
##   <GODOT> --path . --script res://tools/perf_probe_vista.gd
## Not shipped.

const LEVEL: String = "res://scenes/levels/chapter_01/district.tscn"
## Must stay large. At 90 frames the FIRST phase measured ~62 fps and every
## later phase 144, whatever each phase contained — that was shader-pipeline
## compilation, not scene cost, and it read as a fake "the skyline halves your
## framerate". Do not lower this without re-checking phase order independence.
const WARMUP: int = 400
const SAMPLE: int = 120

var _frames: int = 0
var _phase: int = 0            ## 0 = all, 1 = ground hidden, 2 = vista hidden
var _acc: float = 0.0
var _n: int = 0
var _vista: Node3D = null
var _results: Array[float] = []


func _initialize() -> void:
	# Without this the readings pin to the monitor's refresh (a flat 144.0) and
	# the real cost of the skyline is invisible.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var packed: PackedScene = load(LEVEL) as PackedScene
	var level: Node = packed.instantiate()
	root.add_child(level)
	_vista = level.get_node_or_null("CityVista") as Node3D
	if _vista == null:
		push_error("CityVista not found in district — nothing to measure")
		quit(1)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames <= WARMUP:
		return false

	_acc += Engine.get_frames_per_second()
	_n += 1

	if _n < SAMPLE:
		return false

	var avg: float = _acc / float(_n)
	_results.append(avg)
	var tris: int = RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var draws: int = RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var label: String = ["ALL", "NO_GROUND", "VISTA_OFF"][mini(_phase, 2)]
	print("PERF %-10s avg_fps=%6.1f  prims/frame=%8d  draw_calls=%5d"
			% [label, avg, tris, draws])

	_acc = 0.0
	_n = 0
	_frames = 0
	_phase += 1
	if _phase > 2:
		if _results.size() == 3:
			# results: 0 = everything, 1 = ground hidden, 2 = whole vista hidden
			print("PERF outer ground costs %.1f fps | buildings cost %.1f fps"
					% [_results[1] - _results[0], _results[2] - _results[1]])
		return true
	if _phase == 1:
		# isolate the 760 m sand plain from the buildings
		var ground: Node3D = _vista.get_node_or_null("OuterGround") as Node3D
		if ground != null:
			ground.visible = false
	else:
		_vista.visible = false
	return false
