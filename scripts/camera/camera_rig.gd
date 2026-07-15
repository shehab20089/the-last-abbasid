class_name CameraRig
extends Node3D
## Third-person orbit camera (GDD §8.1): mouse + right-stick orbit, SpringArm3D
## wall collision, smoothed follow, pitch clamps, invert-Y option.
## Lock-on camera framing is intentionally absent until combat milestones —
## the camera never rotates against player input (§8.1).

@export var follow_target_path: NodePath
@export var pivot_height: float = 1.4
@export_range(1.0, 30.0) var follow_smoothing: float = 14.0

@export_group("Sensitivity")
@export var mouse_sensitivity: float = 0.0025
@export var stick_sensitivity_degrees: float = 150.0
@export var invert_y: bool = false

@export_group("Pitch limits")
@export_range(-89.0, 0.0) var pitch_min_degrees: float = -62.0
@export_range(0.0, 89.0) var pitch_max_degrees: float = 35.0

@onready var _pitch_pivot: Node3D = $PitchPivot

var _follow_target: Node3D
var _yaw: float = 0.0
var _pitch: float = deg_to_rad(-12.0)

func _ready() -> void:
	_follow_target = get_node_or_null(follow_target_path) as Node3D
	if _follow_target == null:
		push_warning("CameraRig: follow_target_path not assigned; rig will not follow.")
	else:
		global_position = _follow_target.global_position + Vector3(0.0, pivot_height, 0.0)
	# Temporary owner of mouse capture until a pause menu exists (M4 UI work).
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var y_sign: float = -1.0 if invert_y else 1.0
		_yaw -= motion.relative.x * mouse_sensitivity
		_pitch -= motion.relative.y * mouse_sensitivity * y_sign
		_clamp_pitch()
	if event.is_action_pressed(&"pause"):
		_toggle_mouse_capture()

func _physics_process(delta: float) -> void:
	_apply_stick_look(delta)
	rotation.y = _yaw
	_pitch_pivot.rotation.x = _pitch
	_follow(delta)

## Basis for camera-relative movement: yaw only, so slopes never tilt input.
func get_yaw_basis() -> Basis:
	return Basis(Vector3.UP, _yaw)

func _apply_stick_look(delta: float) -> void:
	var look: Vector2 = Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
	if look == Vector2.ZERO:
		return
	var speed: float = deg_to_rad(stick_sensitivity_degrees) * delta
	var y_sign: float = -1.0 if invert_y else 1.0
	_yaw -= look.x * speed
	_pitch -= look.y * speed * y_sign
	_clamp_pitch()

func _follow(delta: float) -> void:
	if _follow_target == null:
		return
	var desired: Vector3 = _follow_target.global_position + Vector3(0.0, pivot_height, 0.0)
	var weight: float = 1.0 - exp(-follow_smoothing * delta)
	global_position = global_position.lerp(desired, weight)

func _clamp_pitch() -> void:
	_pitch = clampf(_pitch, deg_to_rad(pitch_min_degrees), deg_to_rad(pitch_max_degrees))

func _toggle_mouse_capture() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
