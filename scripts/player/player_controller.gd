extends CharacterBody3D
class_name PlayerController

signal interaction_requested

@export var walk_speed: float = 4.2
@export var run_speed: float = 6.5
@export var acceleration: float = 18.0
@export var gravity: float = 20.0
@export var jump_velocity: float = 6.5
@export var water_level: float = 0.0
@export var rotation_smoothing: float = 12.0

@onready var _body_collision: CollisionShape3D = $CollisionShape3D
@onready var _interaction_area: Area3D = $InteractionArea
@onready var _interaction_prompt: Label3D = $InteractionPrompt
@onready var _camera: Camera3D = $CameraRig/Camera3D

var _controls_enabled: bool = true
var _last_safe_position: Vector3 = Vector3.ZERO


func _ready() -> void:
	_last_safe_position = global_position


func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector("turn_left", "turn_right", "throttle_forward", "throttle_reverse")
	var camera_forward := -_camera.global_transform.basis.z
	camera_forward.y = 0.0
	camera_forward = camera_forward.normalized()
	var camera_right := _camera.global_transform.basis.x
	camera_right.y = 0.0
	camera_right = camera_right.normalized()

	var move_direction := camera_right * input_vector.x + camera_forward * -input_vector.y
	if move_direction.length_squared() > 1.0:
		move_direction = move_direction.normalized()

	var speed := run_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed
	var target_velocity := move_direction * speed
	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
		if Input.is_action_just_pressed("brake"):
			velocity.y = jump_velocity
	else:
		velocity.y -= gravity * delta

	if move_direction.length_squared() > 0.001:
		var target_yaw := atan2(-move_direction.x, -move_direction.z)
		var rotation_weight := 1.0 - exp(-rotation_smoothing * delta)
		rotation.y = lerp_angle(rotation.y, target_yaw, rotation_weight)

	move_and_slide()
	if global_position.y < water_level - 0.8:
		reset_to_position(_last_safe_position)
		return
	if is_on_floor():
		_last_safe_position = global_position


func _unhandled_input(event: InputEvent) -> void:
	if not _controls_enabled or not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if key_event.pressed and not key_event.echo and key_event.keycode == KEY_E:
		interaction_requested.emit()
		get_viewport().set_input_as_handled()


func is_body_in_interaction_range(body: Node3D) -> bool:
	return _controls_enabled and _interaction_area.get_overlapping_bodies().has(body)


func set_interaction_prompt_visible(is_visible: bool) -> void:
	_interaction_prompt.visible = is_visible and _controls_enabled


func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	set_physics_process(enabled)
	set_process_unhandled_input(enabled)
	_body_collision.set_deferred("disabled", not enabled)
	_interaction_area.set_deferred("monitoring", enabled)
	visible = enabled
	if enabled and is_inside_tree():
		_camera.make_current()


func reset_to_position(spawn_position: Vector3) -> void:
	global_position = spawn_position
	velocity = Vector3.ZERO
	_last_safe_position = spawn_position
