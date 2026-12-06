extends "res://scripts/exchange_player.gd"
## Side-plane adapter for the shared exchange controller and its footstep events.

const LeanDoor = preload("res://Levels/Tidewatch/door.gd")
const SHUTTER_REACH := 0.38

## Horizontal limits of the gameplay camera along the quay's X axis.
@export var camera_x_limits := Vector2(-0.8, 35.5)
@export_range(0.0, 1.0) var camera_downward_follow := 0.0

var facing := 1.0
var lean_door: LeanDoor
var leaning: bool:
	get:
		return lean_door != null
var lean_reach := 0.0
var _pivot_home: Vector3
var concealed := false
var drain_exit: Node3D
var _shade := ShaderMaterial.new()
var _shade_meshes: Array[MeshInstance3D] = []
var _in_shade := false


func set_hide_pose(hidden: bool) -> void:
	concealed = hidden
	set_interaction_locked(hidden)
	visual_pivot.position.z = _pivot_home.z - 0.68 if hidden else _pivot_home.z
	_step_distance = 0.0
	_consecutive_steps = 0
	_air_time = 0.0


func update_shade(in_shade: bool) -> void:
	if in_shade == _in_shade:
		return
	_in_shade = in_shade
	for mesh in _shade_meshes:
		mesh.material_overlay = _shade if in_shade else null


func _ready() -> void:
	_pivot_home = $VisualPivot.position
	# Resolve Rook's movement intent before the level handles interaction.
	process_physics_priority = -1
	super._ready()
	_shade.shader = preload("res://Levels/Tidewatch/rook_shade.gdshader")
	for mesh: MeshInstance3D in visual_pivot.find_children("*", "MeshInstance3D", true, false):
		if mesh.material_overlay == null:
			_shade_meshes.append(mesh)


func handle_phase_1_movement(delta: float) -> Vector3:
	var axis := Input.get_axis("move_left", "move_right")
	if not is_zero_approx(axis):
		facing = signf(axis)
	lean_door = shutter_ahead(axis)
	var direction := Vector3.RIGHT * axis
	_update_phase_1_ground_velocity(Vector3.ZERO if leaning else direction, delta)
	velocity.z = 0.0
	return Vector3.RIGHT * facing if leaning else direction


func shutter_ahead(axis: float) -> LeanDoor:
	if is_zero_approx(axis) or not is_on_floor() or Input.is_action_just_pressed("jump"):
		return null
	var shoulder := global_position + Vector3.UP * 0.35
	var end := shoulder + Vector3.RIGHT * signf(axis) * SHUTTER_REACH
	var ray := PhysicsRayQueryParameters3D.create(shoulder, end, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var panel := hit.get("collider") as StaticBody3D
	if panel == null:
		return null
	var door := panel.get_parent() as LeanDoor
	return door if door != null and door.can_peek and not door.opened else null


func _physics_process(delta: float) -> void:
	if interaction_locked:
		lean_door = null
	super._physics_process(delta)
	var reach := 0.44 * facing if leaning else 0.0
	if leaning:
		# Keep the head and shot origin on this side of solid geometry.
		var head := global_position + Vector3.UP * 0.63
		var ray := PhysicsRayQueryParameters3D.create(head, head + Vector3.RIGHT * reach, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			reach = facing * maxf(0.0, head.distance_to(hit.position) - 0.12)
	lean_reach = move_toward(lean_reach, reach, delta * 3.6)
	visual_pivot.position.x = _pivot_home.x + lean_reach * 0.48
	visual_pivot.rotation.z = -lean_reach * 0.58 * cos(visual_pivot.rotation.y)
	$ExposureSensor.position.x = lean_reach


func _update_phase_camera() -> void:
	if overview_camera == null:
		return
	var lead := facing * 2.9 if leaning else clampf(velocity.x * 0.25, -1.1, 1.1) + 0.8
	var look_x := drain_exit.global_position.x + 0.8 if drain_exit != null else position.x + lead
	var camera_x := clampf(look_x, camera_x_limits.x, camera_x_limits.y)
	var elevation := position.y - 0.5
	var camera_y := 1.67 + maxf(elevation, 0.0) * 0.18 + minf(elevation, 0.0) * camera_downward_follow
	var target := Vector3(camera_x, camera_y, 0)
	_focus = _focus.lerp(target, 1.0 - exp(-6.5 * get_physics_process_delta_time()))
	overview_camera.position = _focus + Vector3(0, 2.4, 14)
	overview_camera.look_at(_focus)
