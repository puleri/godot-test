extends "res://scripts/exchange_player.gd"

const OPENING_OFFSET := Vector3(4.0, 12.0, 20.0)
const STREET_OFFSET := Vector3(2.0, 12.0, 10.8)

func snap_camera() -> void:
	_focus = _target()
	_place_camera(1.0)

func _ready() -> void:
	super._ready()
	snap_camera()

func _update_phase_camera() -> void:
	if overview_camera == null:
		return
	var weight := 1.0 - exp(-5.0 * get_physics_process_delta_time())
	_focus = _focus.lerp(_target(), weight)
	_place_camera(weight)

func _target() -> Vector3:
	var reveal := 1.0 - smoothstep(-32.0, -25.0, global_position.x)
	var lead := Vector3(velocity.x, 0.0, velocity.z) * 0.17
	return global_position + Vector3(1.15, 0.28, -0.8) + lead \
		+ Vector3(-4.5, -0.55, 3.6) * reveal + Vector3(2.5, 0.1, -2.3) * _market_preview()

func _place_camera(weight: float) -> void:
	var reveal := 1.0 - smoothstep(-32.0, -25.0, global_position.x)
	var offset := STREET_OFFSET.lerp(OPENING_OFFSET, reveal)
	var size := lerpf(10.8 + _market_preview() * 5.6, 15.5, reveal)
	overview_camera.size = lerpf(overview_camera.size, size, weight)
	overview_camera.global_position = _focus + offset
	overview_camera.look_at(_focus)


func _market_preview() -> float:
	return smoothstep(-23.0, -20.6, global_position.x) * (1.0 - smoothstep(-13.0, -7.0, global_position.x))
