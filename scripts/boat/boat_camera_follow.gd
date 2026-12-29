extends Node3D

@export var position_smoothing: float = 5.5
@export var rotation_smoothing: float = 4.2

var _target: Node3D


func _ready() -> void:
	_target = get_parent() as Node3D
	if _target == null:
		return
	global_position = _target.global_position
	global_rotation = Vector3(0.0, _target.global_rotation.y, 0.0)


func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return

	var position_weight := 1.0 - exp(-position_smoothing * delta)
	var rotation_weight := 1.0 - exp(-rotation_smoothing * delta)
	global_position = global_position.lerp(_target.global_position, position_weight)
	global_rotation.y = lerp_angle(global_rotation.y, _target.global_rotation.y, rotation_weight)
