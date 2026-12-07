extends CanvasLayer
## Build a soft visibility mask at the shutters, after the world grade and before the HUD.

const INK_FOG := preload("res://Levels/Tidewatch/ink_fog.gdshader")
const SHUTTER_EDGE := Vector2(-0.18, 0.18)
const NO_EDGES := Vector2(-INF, INF)
const INACTIVE_SHADER_EDGES := Vector2(-1000000.0, 1000000.0)
const PEEK_SECONDS := 0.30
const RECOVER_SECONDS := 0.22

var visibility_span := NO_EDGES
var exterior_holds: Array[Node3D] = []
var _camera: Camera3D
var _shutters: Array[Node3D] = []
var _amounts := PackedFloat32Array()
var _obscured_sides := PackedInt32Array()
var _transition_edges := NO_EDGES
var _transition_density := Vector2.ZERO
var _capture := BackBufferCopy.new()
var _surface := ColorRect.new()
var _ink := ShaderMaterial.new()


func setup(camera: Camera3D, shutters: Array[Node3D]) -> void:
	_camera = camera
	_shutters.assign(shutters)
	_amounts.resize(_shutters.size())
	_obscured_sides.resize(_shutters.size())
	for i in _shutters.size():
		_amounts[i] = 0.0 if _shutters[i].opened else 1.0

	layer = 0
	# The world grade already samples a screen copy. Take a fresh copy of its output.
	_capture.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_capture)
	_ink.shader = INK_FOG
	_surface.material = _ink
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_surface)


func update_view(rook_x: float, peeked_shutter: Node3D, delta := 0.0) -> void:
	visibility_span = NO_EDGES
	var closed_edges := NO_EDGES
	_transition_edges = NO_EDGES
	_transition_density = Vector2.ZERO
	for i in _shutters.size():
		var shutter := _shutters[i]
		var shutter_x := shutter.global_position.x
		var hidden: bool = not shutter.opened and shutter != peeked_shutter
		if hidden:
			_obscured_sides[i] = 0 if shutter_x < rook_x else 1
		# Keep the remaining haze in the room when Rook crosses a rising shutter.
		var side := _obscured_sides[i]
		if hidden:
			visibility_span[side] = _near_edge(visibility_span[side], shutter_x, side)
		if not exterior_holds.has(shutter):
			var duration := RECOVER_SECONDS if hidden else PEEK_SECONDS
			_amounts[i] = move_toward(_amounts[i], 1.0 if hidden else 0.0, delta / duration)

		if _amounts[i] >= 1.0:
			closed_edges[side] = _near_edge(closed_edges[side], shutter_x, side)
		elif _amounts[i] > 0.0 and _near_edge(_transition_edges[side], shutter_x, side) == shutter_x:
			_transition_edges[side] = shutter_x
			_transition_density[side] = smoothstep(0.0, 1.0, _amounts[i])

	var view_size := _camera.get_viewport().get_visible_rect().size
	var origin := _camera.unproject_position(Vector3.ZERO)
	var unit_x := _camera.unproject_position(Vector3.RIGHT).x - origin.x
	var unit_y := origin.y - _camera.unproject_position(Vector3.UP).y
	var left_view := -origin.x / unit_x
	var right_view := (view_size.x - origin.x) / unit_x
	_surface.visible = maxf(closed_edges.x, _transition_edges.x) > left_view - 1.0 		or minf(closed_edges.y, _transition_edges.y) < right_view + 1.0
	_capture.visible = _surface.visible
	if not _surface.visible:
		return

	_ink.set_shader_parameter("origin_uv", origin / view_size)
	_ink.set_shader_parameter("units_across_view", view_size / Vector2(unit_x, unit_y))
	_ink.set_shader_parameter("closed_edges", _shader_edges(closed_edges))
	_ink.set_shader_parameter("transition_edges", _shader_edges(_transition_edges))
	_ink.set_shader_parameter("transition_density", _transition_density)


func can_see_x(world_x: float) -> bool:
	return world_x >= visibility_span.x and world_x <= visibility_span.y


func hound_visibility_at(world_x: float) -> float:
	if not can_see_x(world_x):
		return 0.0
	var haze := 0.0
	if world_x < _transition_edges.x:
		haze = _transition_density.x
	if world_x > _transition_edges.y:
		haze = maxf(haze, _transition_density.y)
	return 1.0 - smoothstep(0.02, 0.66, haze)


func _near_edge(current: float, candidate: float, side: int) -> float:
	return maxf(current, candidate) if side == 0 else minf(current, candidate)


func _shader_edges(edges: Vector2) -> Vector2:
	return Vector2(maxf(edges.x, INACTIVE_SHADER_EDGES.x),
		minf(edges.y, INACTIVE_SHADER_EDGES.y)) + SHUTTER_EDGE
