extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var camera: Camera3D = $Camera3D
@onready var prompt: Label = $UI/Prompt
@onready var title: Label = $UI/Title
@onready var beam: MeshInstance3D = $Beam
@onready var exit_mark: MeshInstance3D = $ExitMark
var lit := false
var finished := false
var transitioning := false
var previous_aspect: int

func _ready() -> void:
	camera.make_current()
	_make_spotlight(2.77, true)
	beam.mesh = _spotlight_mesh()
	previous_aspect = get_tree().root.content_scale_aspect
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	player.max_x = 3.4
	beam.visible = false
	exit_mark.visible = false

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		return
	player.set_in_spotlight((player.position.x >= 0.2 and player.position.x <= 5.3) or (lit and player.position.x >= 13.4))
	if finished:
		return
	if not lit:
		if absf(player.position.x - 2.0) < 1.7:
			prompt.text = "E / B  ·  LIGHT THE LANTERN"
			if Input.is_action_just_pressed("interact"):
				light_lantern()
		else:
			prompt.text = "A / D OR STICK  ·  MOVE"
	elif not transitioning:
		prompt.text = "FOLLOW THE LIGHT"
		if player.position.x >= 14.5:
			finished = true
			player.locked = true
			title.text = "PEE PEE POO POO"
			prompt.text = "R  ·  RESTART"

func light_lantern() -> void:
	lit = true
	transitioning = true
	player.locked = true
	beam.visible = true
	exit_mark.visible = true
	prompt.text = ""
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(0.7)
	tween.tween_property(camera, "position:x", 8.0, 2.4)
	tween.tween_callback(func(): transitioning = false; player.min_x = 0.1; player.max_x = 15.8; player.locked = false)

func _exit_tree() -> void:
	get_tree().root.content_scale_aspect = previous_aspect

func _spotlight_mesh() -> ArrayMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color.html("d7d3cd")
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	surface.add_vertex(Vector3(-3, 0, 0))
	surface.add_vertex(Vector3(3, 0, 0))
	surface.add_vertex(Vector3(0, 3.57, 0))
	return surface.commit()

func _make_spotlight(x: float, visible_at_start: bool) -> void:
	var spot := MeshInstance3D.new()
	spot.name = "ArrivalSpotlight"
	spot.position = Vector3(x, 0, -1.4)
	spot.mesh = _spotlight_mesh()
	spot.visible = visible_at_start
	add_child(spot)

func pause_control_lines() -> PackedStringArray:
	return PackedStringArray(["Left stick / D-pad · Move sideways", "Cross · Jump", "Circle · Light lantern", "L1 / R1 · Quiet walk / run", "R · Restart"])
