extends CanvasLayer
## Follow Rook in screen space while revealing the opening shot.

const HOLD_SECONDS := 1.6
const OPEN_SECONDS := 0.95

@onready var _camera: Camera3D = $"../Camera"
@onready var _rook: Node3D = $"../Player"
@onready var _material: ShaderMaterial = $Mask.material

var _elapsed := 0.0


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= HOLD_SECONDS + OPEN_SECONDS:
		queue_free()
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var center := _camera.unproject_position(_rook.global_position + Vector3.UP * 0.23)
	_material.set_shader_parameter("center", center / viewport_size)
	_material.set_shader_parameter("progress", clampf((_elapsed - HOLD_SECONDS) / OPEN_SECONDS, 0.0, 1.0))
