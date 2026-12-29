extends MeshInstance3D

@export var follow_target_path: NodePath = NodePath("../Boat")

var _follow_target: Node3D
var _boat_controller: BoatController
var _water_material: ShaderMaterial
var _surface_height: float = 0.0


func _ready() -> void:
	_surface_height = global_position.y
	_follow_target = get_node_or_null(follow_target_path) as Node3D
	_boat_controller = _follow_target as BoatController
	_water_material = get_surface_override_material(0) as ShaderMaterial


func _process(_delta: float) -> void:
	if not is_instance_valid(_follow_target):
		return

	var target_position := _follow_target.global_position
	global_position = Vector3(target_position.x, _surface_height, target_position.z)
	if _boat_controller == null or _water_material == null:
		return

	var movement_direction := -_boat_controller.global_transform.basis.z
	if _boat_controller.forward_speed < 0.0:
		movement_direction = -movement_direction
	var speed_ratio := clampf(absf(_boat_controller.forward_speed) / maxf(_boat_controller.max_speed, 0.01), 0.0, 1.0)
	_water_material.set_shader_parameter("boat_world_position", Vector2(target_position.x, target_position.z))
	_water_material.set_shader_parameter("boat_direction", Vector2(movement_direction.x, movement_direction.z).normalized())
	_water_material.set_shader_parameter("wake_strength", smoothstep(0.08, 0.55, speed_ratio))
