extends "res://scripts/player_controller.gd"

var locked := false
var min_x := -8.0
var max_x := 3.4
var in_spotlight := false
var ink: StandardMaterial3D
var paper: StandardMaterial3D

func _configure_phase_1_camera() -> void:
	pass

func _update_phase_camera() -> void:
	pass

func handle_phase_1_movement(delta: float) -> Vector3:
	var direction := Vector3(Input.get_axis("move_left", "move_right"), 0.0, 0.0)
	_update_phase_1_ground_velocity(direction, delta)
	return direction

func _physics_process(delta: float) -> void:
	interaction_locked = locked
	super._physics_process(delta)
	position.x = clampf(position.x, min_x, max_x)
	position.z = 0.0

func _ready() -> void:
	super._ready()
	ink = _flat(Color.html("2c2c2e"))
	paper = _flat(Color.html("d7d3cd"))
	_apply_flat_materials($VisualPivot)

func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material

func set_in_spotlight(value: bool) -> void:
	if in_spotlight != value:
		in_spotlight = value
		_apply_flat_materials($VisualPivot)

func _apply_flat_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh:
			for i in mesh_node.mesh.get_surface_count():
				mesh_node.set_surface_override_material(i, ink if i == 0 else paper)
	for child in node.get_children():
		_apply_flat_materials(child)
