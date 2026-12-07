extends CanvasLayer
## Composite each opaque exterior above the ink fog, then fade it as one surface.

const CLEAR_SECONDS := 0.16
const RETURN_SECONDS := 0.22
const FIRST_RENDER_LAYER := 1 << 18
# Horizontal extent from each shutter to the far end of its exterior.
const BUILDING_WIDTHS := [12.0, 7.1]

var _camera: Camera3D
var _exteriors: Array[Dictionary] = []


func setup(
	camera: Camera3D, shutters: Array[Node3D], models: Array[Node3D], world_grade: ShaderMaterial
) -> void:
	_camera = camera
	var exterior_grade := world_grade.duplicate() as ShaderMaterial
	exterior_grade.set_shader_parameter("grade_canvas_texture", true)
	for i in models.size():
		var render_layer := FIRST_RENDER_LAYER << i
		_camera.cull_mask &= ~render_layer
		for mesh: VisualInstance3D in models[i].find_children("*", "VisualInstance3D", true, false):
			mesh.layers = render_layer
			if mesh is Light3D:
				mesh.light_cull_mask = render_layer
			elif mesh is GeometryInstance3D:
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var viewport := SubViewport.new()
		viewport.world_3d = get_viewport().find_world_3d()
		viewport.transparent_bg = true
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(viewport)

		var exterior_camera := Camera3D.new()
		exterior_camera.cull_mask = render_layer
		exterior_camera.current = true
		viewport.add_child(exterior_camera)

		var overlay := TextureRect.new()
		overlay.texture = viewport.get_texture()
		# Grade the transparent exterior texture as it is composited over the fog.
		overlay.material = exterior_grade
		overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.hide()
		add_child(overlay)
		_exteriors.append({
			"door": shutters[i], "viewport": viewport, "camera": exterior_camera,
			"overlay": overlay, "opacity": 1.0, "width": BUILDING_WIDTHS[i],
		})


func update_view(peeked: Node3D, delta: float) -> Array[Node3D]:
	var holds: Array[Node3D] = []
	var view_size := get_viewport().get_visible_rect().size
	for exterior in _exteriors:
		var door: Node3D = exterior.door
		var reveal: bool = door.opened or door == peeked
		var duration := CLEAR_SECONDS if reveal else RETURN_SECONDS
		var opacity := move_toward(exterior.opacity, 0.0 if reveal else 1.0, delta / duration)
		exterior.opacity = opacity
		if reveal and opacity > 0.0:
			holds.append(door)

		var start := _camera.unproject_position(door.global_position - Vector3.RIGHT * 0.5).x
		var end := _camera.unproject_position(door.global_position + Vector3.RIGHT * exterior.width).x
		var in_view := opacity > 0.0 and start < view_size.x and end > 0.0
		var viewport: SubViewport = exterior.viewport
		var overlay: TextureRect = exterior.overlay
		overlay.visible = in_view
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if in_view else SubViewport.UPDATE_DISABLED
		if in_view:
			viewport.size = Vector2i(view_size)
			var view: Camera3D = exterior.camera
			view.global_transform = _camera.global_transform
			view.projection = _camera.projection
			view.keep_aspect = _camera.keep_aspect
			view.size = _camera.size
			view.near = _camera.near
			view.far = _camera.far
			overlay.modulate.a = smoothstep(0.0, 1.0, opacity)
	return holds
