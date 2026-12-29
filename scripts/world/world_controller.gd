extends Node3D

@onready var _player: PlayerController = $Player
@onready var _boat: BoatController = $Boat
@onready var _player_spawn: Marker3D = $Harbor/PlayerSpawn
@onready var _player_camera: Camera3D = $Player/CameraRig/Camera3D
@onready var _boat_camera: Camera3D = $Boat/CameraPivot/Camera3D

var _is_embarked: bool = false


func _ready() -> void:
	_player.reset_to_position(_player_spawn.global_position)
	_player.interaction_requested.connect(_on_player_interaction_requested)
	_boat.set_physics_process(false)
	_boat_camera.current = false
	_player.set_controls_enabled(true)
	_player_camera.make_current()


func _process(_delta: float) -> void:
	if _is_embarked:
		_player.set_interaction_prompt_visible(false)
		return
	_player.set_interaction_prompt_visible(_player.is_body_in_interaction_range(_boat))


func _unhandled_input(event: InputEvent) -> void:
	if _is_embarked and event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_E:
			_disembark()
			get_viewport().set_input_as_handled()


func _on_player_interaction_requested() -> void:
	if not _is_embarked and _player.is_body_in_interaction_range(_boat):
		_embark()


func _embark() -> void:
	_is_embarked = true
	_player.set_interaction_prompt_visible(false)
	_player.set_controls_enabled(false)
	_boat.set_physics_process(true)
	_boat_camera.make_current()


func _disembark() -> void:
	_is_embarked = false
	_boat.set_physics_process(false)
	_player.reset_to_position(_player_spawn.global_position)
	_player.set_controls_enabled(true)
	_player_camera.make_current()
