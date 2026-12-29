extends CharacterBody3D
class_name BoatController

@export var max_speed: float = 12.0
@export var acceleration: float = 5.0
@export var reverse_speed: float = 4.0
@export var turn_speed: float = 1.45
@export var water_drag: float = 0.7
@export var brake_strength: float = 5.0

var forward_speed: float = 0.0


func _physics_process(delta: float) -> void:
	var throttle := Input.get_axis("throttle_reverse", "throttle_forward")
	var steering := Input.get_axis("turn_left", "turn_right")

	if throttle > 0.0:
		forward_speed = move_toward(forward_speed, max_speed, acceleration * delta)
	elif throttle < 0.0:
		forward_speed = move_toward(forward_speed, -reverse_speed, acceleration * delta)
	else:
		forward_speed = move_toward(forward_speed, 0.0, water_drag * delta)

	if Input.is_action_pressed("brake"):
		forward_speed = move_toward(forward_speed, 0.0, brake_strength * delta)

	var steering_factor := clampf(absf(forward_speed) / 3.0, 0.15, 1.0)
	rotate_y(-steering * turn_speed * steering_factor * delta)

	var forward := -global_transform.basis.z
	velocity = forward * forward_speed
	move_and_slide()
