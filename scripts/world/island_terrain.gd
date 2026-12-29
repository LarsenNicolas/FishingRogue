extends Node3D

const GRID_X_SEGMENTS: int = 128
const GRID_Z_SEGMENTS: int = 156

@export var model_path: NodePath = NodePath("IslandModel")

@onready var _collision_shape: CollisionShape3D = $StaticBody3D/CollisionShape3D


func _ready() -> void:
	_build_walkable_collision()


func _build_walkable_collision() -> void:
	var source := get_node_or_null(model_path) as Node3D
	if source == null:
		push_error("Island terrain collision could not find its GLB model.")
		return

	var mesh_instances: Array[MeshInstance3D] = []
	_collect_mesh_instances(source, mesh_instances)
	if mesh_instances.is_empty():
		push_error("Island GLB contains no MeshInstance3D nodes for collision sampling.")
		return

	var source_inverse := source.global_transform.affine_inverse()
	var bounds_min := Vector3(INF, INF, INF)
	var bounds_max := Vector3(-INF, -INF, -INF)
	var has_bounds := false
	for bounds_mesh_instance in mesh_instances:
		if bounds_mesh_instance.mesh == null:
			continue
		var local_bounds := bounds_mesh_instance.mesh.get_aabb()
		var bounds_transform := source_inverse * bounds_mesh_instance.global_transform
		for corner_index in range(8):
			var corner := local_bounds.position
			if (corner_index & 1) != 0:
				corner.x += local_bounds.size.x
			if (corner_index & 2) != 0:
				corner.y += local_bounds.size.y
			if (corner_index & 4) != 0:
				corner.z += local_bounds.size.z
			var bounds_point := bounds_transform * corner
			bounds_min = Vector3(minf(bounds_min.x, bounds_point.x), minf(bounds_min.y, bounds_point.y), minf(bounds_min.z, bounds_point.z))
			bounds_max = Vector3(maxf(bounds_max.x, bounds_point.x), maxf(bounds_max.y, bounds_point.y), maxf(bounds_max.z, bounds_point.z))
			has_bounds = true

	if not has_bounds:
		push_error("Island GLB has no usable mesh bounds.")
		return

	var x_span := bounds_max.x - bounds_min.x
	var z_span := bounds_max.z - bounds_min.z
	if x_span <= 0.0 or z_span <= 0.0:
		push_error("Island GLB has invalid horizontal bounds.")
		return

	var grid_width := GRID_X_SEGMENTS + 1
	var grid_depth := GRID_Z_SEGMENTS + 1
	var sample_count := grid_width * grid_depth
	var heights := PackedFloat32Array()
	heights.resize(sample_count)
	var occupied := PackedByteArray()
	occupied.resize(sample_count)
	for index in range(sample_count):
		heights[index] = -INF

	for sample_mesh_instance in mesh_instances:
		if sample_mesh_instance.mesh == null:
			continue
		var sample_transform := source_inverse * sample_mesh_instance.global_transform
		for surface_index in range(sample_mesh_instance.mesh.get_surface_count()):
			var arrays := sample_mesh_instance.mesh.surface_get_arrays(surface_index)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for vertex_index in range(vertices.size()):
				var source_vertex := sample_transform * vertices[vertex_index]
				var sample_x := clampi(roundi((source_vertex.x - bounds_min.x) / x_span * GRID_X_SEGMENTS), 0, GRID_X_SEGMENTS)
				var sample_z := clampi(roundi((source_vertex.z - bounds_min.z) / z_span * GRID_Z_SEGMENTS), 0, GRID_Z_SEGMENTS)
				var vertex_sample_index := sample_x * grid_depth + sample_z
				if source_vertex.y > heights[vertex_sample_index]:
					heights[vertex_sample_index] = source_vertex.y
					occupied[vertex_sample_index] = 1

	var filled_heights := heights.duplicate()
	var filled_occupied := occupied.duplicate()
	for fill_x in range(1, GRID_X_SEGMENTS):
		for fill_z in range(1, GRID_Z_SEGMENTS):
			var fill_sample_index := fill_x * grid_depth + fill_z
			if occupied[fill_sample_index] != 0:
				continue
			var height_sum: float = 0.0
			var neighbor_count: int = 0
			for offset_x in range(-1, 2):
				for offset_z in range(-1, 2):
					if offset_x == 0 and offset_z == 0:
						continue
					var neighbor_index := (fill_x + offset_x) * grid_depth + fill_z + offset_z
					if occupied[neighbor_index] != 0:
						height_sum += heights[neighbor_index]
						neighbor_count += 1
			if neighbor_count >= 6:
				filled_heights[fill_sample_index] = height_sum / float(neighbor_count)
				filled_occupied[fill_sample_index] = 1

	heights = filled_heights
	occupied = filled_occupied
	var x_step := x_span / float(GRID_X_SEGMENTS)
	var z_step := z_span / float(GRID_Z_SEGMENTS)
	var surface_tool := SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangle_count: int = 0
	for cell_x in range(GRID_X_SEGMENTS):
		for cell_z in range(GRID_Z_SEGMENTS):
			var index_a := cell_x * grid_depth + cell_z
			var index_b := index_a + 1
			var index_d := (cell_x + 1) * grid_depth + cell_z
			var index_c := index_d + 1
			var valid_a := occupied[index_a] != 0
			var valid_b := occupied[index_b] != 0
			var valid_c := occupied[index_c] != 0
			var valid_d := occupied[index_d] != 0
			var point_a := _grid_point(cell_x, cell_z, heights, bounds_min, x_step, z_step, grid_depth)
			var point_b := _grid_point(cell_x, cell_z + 1, heights, bounds_min, x_step, z_step, grid_depth)
			var point_c := _grid_point(cell_x + 1, cell_z + 1, heights, bounds_min, x_step, z_step, grid_depth)
			var point_d := _grid_point(cell_x + 1, cell_z, heights, bounds_min, x_step, z_step, grid_depth)
			if valid_a and valid_b and valid_c and valid_d:
				_add_triangle(surface_tool, point_a, point_b, point_c)
				_add_triangle(surface_tool, point_a, point_c, point_d)
				triangle_count += 2
			elif valid_a and valid_b and valid_c:
				_add_triangle(surface_tool, point_a, point_b, point_c)
				triangle_count += 1
			elif valid_a and valid_c and valid_d:
				_add_triangle(surface_tool, point_a, point_c, point_d)
				triangle_count += 1
			elif valid_a and valid_b and valid_d:
				_add_triangle(surface_tool, point_a, point_b, point_d)
				triangle_count += 1
			elif valid_b and valid_c and valid_d:
				_add_triangle(surface_tool, point_b, point_c, point_d)
				triangle_count += 1

	if triangle_count == 0:
		push_error("Island walkable collision produced no terrain triangles.")
		return

	surface_tool.generate_normals()
	var collision_mesh := surface_tool.commit()
	var terrain_shape := collision_mesh.create_trimesh_shape()
	terrain_shape.backface_collision = true
	_collision_shape.shape = terrain_shape
	print("Island walkable collision: %d sampled triangles." % triangle_count)


func _collect_mesh_instances(node: Node, output: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		output.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_mesh_instances(child, output)


func _grid_point(
	grid_x: int,
	grid_z: int,
	heights: PackedFloat32Array,
	bounds_min: Vector3,
	x_step: float,
	z_step: float,
	grid_depth: int
) -> Vector3:
	var sample_index := grid_x * grid_depth + grid_z
	return Vector3(bounds_min.x + x_step * float(grid_x), heights[sample_index], bounds_min.z + z_step * float(grid_z))


func _add_triangle(surface_tool: SurfaceTool, point_a: Vector3, point_b: Vector3, point_c: Vector3) -> void:
	surface_tool.add_vertex(point_a)
	surface_tool.add_vertex(point_b)
	surface_tool.add_vertex(point_c)
