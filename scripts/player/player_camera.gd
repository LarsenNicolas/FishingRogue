extends Node3D

@export var initial_distance: float = 4.6
@export var minimum_distance: float = 2.6
@export var maximum_distance: float = 7.0
@export var zoom_step: float = 0.35
@export var mouse_sensitivity: float = 0.003
@export var follow_smoothing: float = 14.0
@export var minimum_pitch_degrees: float = -48.0
@export var maximum_pitch_degrees: float = -5.0

@onready var _target: Marker3D = get_node("../CameraTarget") as Marker3D
@onready var _camera: Camera3D = $Camera3D

var _yaw: float = 0.0
var _pitch: float = deg_to_rad(-12.0)
var _distance: float = 4.6


func _ready() -> void:
	_distance = clampf(initial_distance, minimum_distance, maximum_distance)
	_yaw = (get_parent() as Node3D).global_rotation.y
	global_position = _target.global_position
	_apply_camera_transform()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	var follow_weight := 1.0 - exp(-follow_smoothing * delta)
	global_position = global_position.lerp(_target.global_position, follow_weight)
	_apply_camera_transform()


func _unhandled_input(event: InputEvent) -> void:
	if not _camera.current:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_yaw += motion.relative.x * mouse_sensitivity
		_pitch = clampf(
			_pitch - motion.relative.y * mouse_sensitivity,
			deg_to_rad(minimum_pitch_degrees),
			deg_to_rad(maximum_pitch_degrees)
		)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = maxf(minimum_distance, _distance - zoom_step)
			get_viewport().set_input_as_handled()
		elif mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = minf(maximum_distance, _distance + zoom_step)
			get_viewport().set_input_as_handled()
		elif mouse_button.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed:
		var key_event := event as InputEventKey
		if key_event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()


func _apply_camera_transform() -> void:
	global_rotation = Vector3(_pitch, _yaw, 0.0)
	_camera.position = Vector3(0.0, 0.0, _distance)
