extends Node3D

const STILL_BOB_AMPLITUDE: float = 0.018
const MOVING_BOB_AMPLITUDE: float = 0.038

var _elapsed: float = 0.0
var _boat: BoatController


func _ready() -> void:
	_boat = get_parent() as BoatController


func _process(delta: float) -> void:
	_elapsed += delta
	var speed_ratio: float = 0.0
	if _boat != null:
		speed_ratio = clampf(absf(_boat.forward_speed) / maxf(_boat.max_speed, 0.01), 0.0, 1.0)

	var bob_amplitude := lerpf(STILL_BOB_AMPLITUDE, MOVING_BOB_AMPLITUDE, speed_ratio)
	position.y = sin(_elapsed * 1.35) * bob_amplitude
	var steering := Input.get_axis("turn_left", "turn_right")
	rotation.z = sin(_elapsed * 0.82) * 0.012 - steering * 0.014
	rotation.x = sin(_elapsed * 0.69 + 1.2) * 0.005
