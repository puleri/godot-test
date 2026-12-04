extends "res://scripts/exchange_player.gd"
## Keep the shared movement and noise model while framing the harbor as a cutaway.

const FOLLOW_OFFSET := Vector3(2.2, 5.2, 8.6)
const BRIDGE_OFFSET := Vector3(-1.65, 5.2, 8.6)
const DISPATCH_OFFSET := Vector3(-1.6, 5.7, 8.6)
const FOLLOW_FRAMING := 7.35
const DISPATCH_FRAMING := 10.65

var _delivery_focus := Vector3.ZERO
var _show_delivery := false
var _camera_offset := FOLLOW_OFFSET


func _ready() -> void:
	super._ready()
	snap_camera()


func snap_camera() -> void:
	_focus = _follow_target()
	_camera_offset = FOLLOW_OFFSET
	_frame_camera(FOLLOW_FRAMING)


func frame_delivery(at: Vector3) -> void:
	_delivery_focus = at
	_show_delivery = true


func _update_phase_camera() -> void:
	if overview_camera == null:
		return
	var ease := 1.0 - exp(-5.0 * get_physics_process_delta_time())
	var bridge := _bridge_view_weight()
	var dispatch := 1.0 if _show_delivery else _dispatch_view_weight()
	var target := _follow_target() + Vector3(2.85, 0.08, -0.72) * bridge
	target = _delivery_focus if _show_delivery else target + Vector3(4.3, -0.8, 4.95) * dispatch
	_focus = _focus.lerp(target, ease)
	var width := FOLLOW_FRAMING - _inside_room_weight() * 0.9
	width = lerpf(lerpf(width, 9.8, bridge), DISPATCH_FRAMING, dispatch)
	var bridge_angle := smoothstep(7.05, 7.9, global_position.x) * (1.0 - smoothstep(13.0, 15.45, global_position.x))
	bridge_angle *= smoothstep(-3.0, -2.4, global_position.z)
	var offset := FOLLOW_OFFSET.lerp(BRIDGE_OFFSET, bridge_angle).lerp(DISPATCH_OFFSET, dispatch)
	_camera_offset = _camera_offset.lerp(offset, ease)
	_frame_camera(lerpf(overview_camera.size, width, ease))


func _follow_target() -> Vector3:
	var lead := Vector3(velocity.x, 0, velocity.z) * 0.14
	var landfall := 1.0 - smoothstep(-16.0, -13.0, global_position.x)
	return global_position + Vector3(0.75, 0.28, -0.36) + lead + Vector3(-1.55, -0.35, 0.6) * landfall


func _inside_room_weight() -> float:
	return smoothstep(5.4, 6.3, global_position.x) * (1.0 - smoothstep(8.3, 9.5, global_position.x))


func _bridge_view_weight() -> float:
	var along_bridge := smoothstep(6.95, 7.8, global_position.x) * (1.0 - smoothstep(9.25, 12.2, global_position.x))
	return along_bridge * smoothstep(-3.0, -2.4, global_position.z)


func _dispatch_view_weight() -> float:
	return smoothstep(15.25, 16.5, global_position.x) * smoothstep(-2.35, -0.8, global_position.z)


func _frame_camera(framing: float) -> void:
	overview_camera.size = framing
	overview_camera.global_position = _focus + _camera_offset
	overview_camera.look_at(_focus)
