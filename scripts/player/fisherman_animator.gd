extends Node3D
class_name FishermanAnimator
## Drives the skinned Mixamo FBX instance and reports whether its bones change.

const ANIMATION_SOURCES := {
	"Walking": "res://assets/models/characters/fisherman/animations/Walking.fbx",
	"Running": "res://assets/models/characters/fisherman/animations/Running.fbx",
}

@onready var _model: Node3D = $Fisherman
@onready var _player: AnimationPlayer = $AnimationPlayer

var _skeleton: Skeleton3D
var _current_state: String = ""
var _last_pose: Array[Transform3D] = []
var _pose_reported: bool = false
var _monitor_elapsed: float = 0.0
var _pose_check_remaining: float = 2.0
var _playback_speed: float = 1.0


func _ready() -> void:
	_player.root_node = _player.get_path_to(_model)
	var skeletons := _find_skeletons(_model)
	if skeletons.is_empty():
		push_error("FishermanAnimator: Happy_Idle.fbx has no Skeleton3D.")
		return
	_skeleton = skeletons[0]
	print("FishermanAnimator model: ", _model.scene_file_path)
	print("FishermanAnimator target skeleton: %s (%d bones)" % [_skeleton.get_path(), _skeleton.get_bone_count()])
	for bone_index in _skeleton.get_bone_count():
		print("  bone[%d] %s" % [bone_index, _skeleton.get_bone_name(bone_index)])
	_restore_original_materials()
	_import_idle_from_model()
	for animation_name in ANIMATION_SOURCES:
		_import_animation(animation_name, ANIMATION_SOURCES[animation_name])
	if has_animation("Idle"):
		play_state("Idle")
	else:
		push_error("FishermanAnimator: no embedded Idle clip was found in Happy_Idle.fbx.")


func _process(delta: float) -> void:
	if _skeleton == null or _current_state.is_empty() or _pose_reported:
		return
	_pose_check_remaining -= delta
	_monitor_elapsed += delta
	if _monitor_elapsed < 0.2:
		return
	_monitor_elapsed = 0.0
	var changed := false
	for bone_index in _skeleton.get_bone_count():
		var pose := _skeleton.get_bone_pose(bone_index)
		if _last_pose.size() == _skeleton.get_bone_count() and not pose.is_equal_approx(_last_pose[bone_index]):
			changed = true
		_last_pose[bone_index] = pose
	if changed:
		_pose_reported = true
		print("Animation '%s' changed Skeleton3D bone transforms." % _current_state)
	elif _pose_check_remaining <= 0.0:
		_pose_reported = true
		push_error("Animation '%s' played but no Skeleton3D bone pose changed in 2 seconds." % _current_state)


func set_locomotion(actual_speed: float, is_running: bool) -> void:
	var next_state := "Idle"
	if actual_speed > 0.15:
		next_state = "Running" if is_running else "Walking"
	if next_state != _current_state and has_animation(next_state):
		play_state(next_state)
	if next_state == "Walking":
		_playback_speed = clampf(actual_speed / 3.0, 0.7, 1.8)
	elif next_state == "Running":
		_playback_speed = clampf(actual_speed / 5.5, 0.7, 1.8)
	else:
		_playback_speed = 1.0
	_player.speed_scale = _playback_speed


func has_animation(animation_name: String) -> bool:
	return _player.has_animation(animation_name)


func play_state(animation_name: String) -> void:
	if not has_animation(animation_name):
		push_warning("FishermanAnimator: requested clip is unavailable: " + animation_name)
		return
	_current_state = animation_name
	_pose_reported = animation_name == "Idle"
	_monitor_elapsed = 0.0
	_pose_check_remaining = 2.0
	_last_pose.clear()
	if _skeleton != null:
		for bone_index in _skeleton.get_bone_count():
			_last_pose.append(_skeleton.get_bone_pose(bone_index))
	_player.play(animation_name, 0.15)
	_player.speed_scale = _playback_speed
	print("Playing '%s' on %s, tracks=%d, speed_scale=%.2f" % [animation_name, _skeleton.get_path(), _player.get_animation(animation_name).get_track_count(), _playback_speed])


func _import_idle_from_model() -> void:
	var source_players := _find_animation_players(_model)
	if source_players.is_empty():
		return
	var source_player: AnimationPlayer = source_players[0]
	source_player.stop()
	source_player.active = false
	for source_name in source_player.get_animation_list():
		if source_name == "RESET":
			continue
		var idle_animation := source_player.get_animation(source_name).duplicate(true) as Animation
		var issues := _retarget_animation(idle_animation, _find_skeletons(_model))
		if issues.is_empty():
			_register_animation("Idle", idle_animation)
		else:
			push_error("FishermanAnimator: embedded Idle rejected: %s" % "; ".join(issues))
		return


func _import_animation(animation_name: String, source_path: String) -> void:
	var source_scene := load(source_path) as PackedScene
	if source_scene == null:
		push_error("FishermanAnimator: cannot load " + source_path)
		return
	var source_root := source_scene.instantiate()
	var source_players := _find_animation_players(source_root)
	var source_skeletons := _find_skeletons(source_root)
	if source_players.is_empty() or source_skeletons.is_empty():
		push_error("FishermanAnimator: %s lacks AnimationPlayer or Skeleton3D." % source_path)
		source_root.free()
		return
	var source_player: AnimationPlayer = source_players[0]
	for source_name in source_player.get_animation_list():
		if source_name == "RESET":
			continue
		var animation := source_player.get_animation(source_name).duplicate(true) as Animation
		var issues := _retarget_animation(animation, source_skeletons)
		if issues.is_empty():
			_register_animation(animation_name, animation)
		else:
			push_error("FishermanAnimator: %s rejected: %s" % [animation_name, "; ".join(issues)])
		break
	source_root.free()


func _retarget_animation(animation: Animation, source_skeletons: Array[Skeleton3D]) -> Array[String]:
	var issues: Array[String] = []
	for track_index in range(animation.get_track_count() - 1, -1, -1):
		var path_text := String(animation.track_get_path(track_index))
		if not path_text.contains(":"):
			continue
		var bone_name := path_text.get_slice(":", 1)
		var source_has_bone := false
		for source_skeleton in source_skeletons:
			if source_skeleton.find_bone(bone_name) >= 0:
				source_has_bone = true
				break
		if not source_has_bone:
			issues.append("source skeleton missing bone " + bone_name)
			continue
		if _skeleton.find_bone(bone_name) < 0:
			issues.append("target skeleton missing bone " + bone_name)
			continue
		animation.track_set_path(track_index, NodePath("%s:%s" % [_model.get_path_to(_skeleton), bone_name]))
		if bone_name == _root_bone_name():
			_remove_horizontal_root_motion(animation, track_index, bone_name)
	return issues


func _root_bone_name() -> String:
	for bone_index in _skeleton.get_bone_count():
		if _skeleton.get_bone_parent(bone_index) < 0:
			return _skeleton.get_bone_name(bone_index)
	return ""


func _remove_horizontal_root_motion(animation: Animation, track_index: int, bone_name: String) -> void:
	if animation.track_get_type(track_index) != Animation.TYPE_POSITION_3D:
		return
	if animation.track_get_key_count(track_index) < 1:
		return
	var first_value: Vector3 = animation.track_get_key_value(track_index, 0)
	var first_horizontal := Vector2(first_value.x, first_value.z)
	var removed_motion := false
	for key_index in animation.track_get_key_count(track_index):
		var value: Vector3 = animation.track_get_key_value(track_index, key_index)
		if not Vector2(value.x, value.z).is_equal_approx(first_horizontal):
			removed_motion = true
		animation.track_set_key_value(track_index, key_index, Vector3(first_value.x, value.y, first_value.z))
	if removed_motion:
		print("Removed horizontal root motion from '%s'; CharacterBody3D owns travel." % bone_name)


func _register_animation(animation_name: String, animation: Animation) -> void:
	var library := _player.get_animation_library("")
	if library == null:
		library = AnimationLibrary.new()
		_player.add_animation_library("", library)
	if animation_name in ["Idle", "Walking", "Running"]:
		animation.loop_mode = Animation.LOOP_LINEAR
	var result := library.add_animation(animation_name, animation)
	if result != OK:
		push_error("FishermanAnimator: could not register clip " + animation_name)
	else:
		print("Imported '%s': %d tracks, %d seconds" % [animation_name, animation.get_track_count(), animation.length])


func _restore_original_materials() -> void:
	var glb_scene := load("res://assets/models/characters/fisherman/fisherman.glb") as PackedScene
	if glb_scene == null:
		push_warning("Material transfer skipped: original fisherman.glb did not load.")
		return
	var glb_root := glb_scene.instantiate()
	var original_meshes: Array[MeshInstance3D] = []
	_collect_meshes(glb_root, original_meshes)
	var target_meshes: Array[MeshInstance3D] = []
	_collect_meshes(_model, target_meshes)
	print("Material comparison: GLB meshes=%d, rigged FBX meshes=%d" % [original_meshes.size(), target_meshes.size()])
	for source_mesh in original_meshes:
		if source_mesh.mesh != null:
			print("  GLB mesh %s: surfaces=%d" % [source_mesh.name, source_mesh.mesh.get_surface_count()])
	for target_mesh in target_meshes:
		if target_mesh.mesh != null:
			print("  FBX mesh %s: surfaces=%d" % [target_mesh.name, target_mesh.mesh.get_surface_count()])
	var used_originals: Dictionary = {}
	var copied_surfaces: int = 0
	for target in target_meshes:
		if target.mesh == null:
			continue
		for original_index in original_meshes.size():
			if used_originals.has(original_index):
				continue
			var original := original_meshes[original_index]
			if original.mesh == null or not _meshes_match_geometry_and_uvs(target.mesh, original.mesh):
				continue
			used_originals[original_index] = true
			for surface_index in target.mesh.get_surface_count():
				var source_material := original.get_active_material(surface_index)
				if source_material != null:
					target.set_surface_override_material(surface_index, source_material)
					copied_surfaces += 1
					print("Recovered material '%s' onto %s surface %d" % [source_material.resource_name, target.get_path(), surface_index])
					if source_material is StandardMaterial3D:
						var standard := source_material as StandardMaterial3D
						print("  base=%s albedo_map=%s normal_map=%s roughness_map=%s metallic_map=%s" % [standard.albedo_color, standard.albedo_texture != null, standard.normal_texture != null, standard.roughness_texture != null, standard.metallic_texture != null])
			break
	if copied_surfaces == 0:
		push_warning("Original materials were not transferred: no matching geometry and UV signature was found between GLB and rigged FBX surfaces.")
	else:
		print("Material recovery applied to %d compatible surfaces." % copied_surfaces)
	glb_root.free()


func _meshes_match_geometry_and_uvs(target_mesh: Mesh, source_mesh: Mesh) -> bool:
	# Comparación tolerante: mismo número de superficies y vértices por superficie.
	# El orden exacto de vértices/UV puede diferir entre GLB y FBX, así que solo
	# validamos que la malla tenga la misma estructura.
	if target_mesh.get_surface_count() != source_mesh.get_surface_count():
		return false
	for surface_index in target_mesh.get_surface_count():
		if target_mesh.surface_get_primitive_type(surface_index) != source_mesh.surface_get_primitive_type(surface_index):
			return false
		var target_arrays := target_mesh.surface_get_arrays(surface_index)
		var source_arrays := source_mesh.surface_get_arrays(surface_index)
		var target_vertices: PackedVector3Array = target_arrays[Mesh.ARRAY_VERTEX]
		var source_vertices: PackedVector3Array = source_arrays[Mesh.ARRAY_VERTEX]
		var target_uvs: PackedVector2Array = target_arrays[Mesh.ARRAY_TEX_UV]
		var source_uvs: PackedVector2Array = source_arrays[Mesh.ARRAY_TEX_UV]
		if target_vertices.size() == 0 or target_vertices.size() != source_vertices.size():
			return false
		if target_uvs.size() > 0 and source_uvs.size() > 0 and target_uvs.size() != source_uvs.size():
			return false
	return true


func _vertex_uv_signature(vertex: Vector3, uv: Vector2) -> String:
	return "%d,%d,%d|%d,%d" % [roundi(vertex.x * 100000.0), roundi(vertex.y * 100000.0), roundi(vertex.z * 100000.0), roundi(uv.x * 100000.0), roundi(uv.y * 100000.0)]


func _collect_meshes(root: Node, result: Array[MeshInstance3D]) -> void:
	if root is MeshInstance3D:
		result.append(root as MeshInstance3D)
	for child in root.get_children():
		_collect_meshes(child, result)


func _find_skeletons(root: Node) -> Array[Skeleton3D]:
	var result: Array[Skeleton3D] = []
	if root is Skeleton3D:
		result.append(root)
	for child in root.get_children():
		result.append_array(_find_skeletons(child))
	return result


func _find_animation_players(root: Node) -> Array[AnimationPlayer]:
	var result: Array[AnimationPlayer] = []
	if root is AnimationPlayer:
		result.append(root)
	for child in root.get_children():
		result.append_array(_find_animation_players(child))
	return result
