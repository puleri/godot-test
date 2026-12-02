extends "res://scripts/exchange_player.gd"
## Keep the shared movement and noise model while framing the harbor as a cutaway.

const FOLLOW_OFFSET := Vector3(2.2, 5.2, 8.6)
const FOLLOW_FRAMING := 7.35

var _delivery_focus := Vector3.ZERO
var _show_delivery := false


func _ready() -> void:
	super._ready()
	snap_camera()


func snap_camera() -> void:
	_focus = _follow_target()
	_frame_camera(FOLLOW_FRAMING)


func frame_delivery(at: Vector3) -> void:
	_delivery_focus = at
	_show_delivery = true


func _update_phase_camera() -> void:
	if overview_camera == null:
		return
	var ease := 1.0 - exp(-5.0 * get_physics_process_delta_time())
	var target := _delivery_focus if _show_delivery else _follow_target()
	_focus = _focus.lerp(target, ease)
	var width := FOLLOW_FRAMING - _inside_room_weight() * 0.9
	var goal := 9.4 if _show_delivery else width
	_frame_camera(lerpf(overview_camera.size, goal, ease))


func _follow_target() -> Vector3:
	var lead := Vector3(velocity.x, 0, velocity.z) * 0.14
	return global_position + Vector3(0.75, 0.28, -0.36) + lead


func _inside_room_weight() -> float:
	return smoothstep(5.4, 6.3, global_position.x) * (1.0 - smoothstep(8.3, 9.5, global_position.x))


func _frame_camera(framing: float) -> void:
	overview_camera.size = framing
	overview_camera.global_position = _focus + FOLLOW_OFFSET
	overview_camera.look_at(_focus)
