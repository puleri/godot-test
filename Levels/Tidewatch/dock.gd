extends Node3D
## Original dock geometry. X is the side-scrolling axis, Y is height.

const Door = preload("res://Levels/Tidewatch/door.gd")
const Arch = preload("res://Mesh/Harboretum-Mesh/habor_archway.tscn")
const Barrel = preload("res://Modules/Props/CargoBarrel.tscn")
const Rail = preload("res://Mesh/Harboretum-Mesh/stone_railing.tscn")
const METAL := Color("45423d")
const STONE := Color("8f8677")
const WOOD := Color("a49984")
const TRIM := Color("655b4c")
const GOLD := Color("e6cf99")
const PAPER := Color("f1e6cc")
const EDGE := Color("49463f")
const QUAY_DARK := Color("35312d")
const LETTERING := preload("res://UI/Fonts/ROOK-BLOCK.otf")

@export var doors: Array[Node3D] = []
var lean_doors: Array[Node3D] = []
var lamps: Array[StaticBody3D] = []
@export var escape_gate: Node3D
@export var winch: Node3D
@export var beacon: MeshInstance3D
@export var slingshot: Node3D
@export var _wheel: Node3D
@export var _indicator: Node3D
var _materials: Dictionary = {}


func _ready() -> void:
	# Duplicated fixtures and shutters keep their gameplay groups in the editor.
	for door in get_tree().get_nodes_in_group("tidewatch_lean_doors"):
		if door is Door and is_ancestor_of(door):
			lean_doors.append(door)
	for lamp in get_tree().get_nodes_in_group("tidewatch_breakable_lamps"):
		if lamp is StaticBody3D and is_ancestor_of(lamp):
			lamps.append(lamp)


func build() -> void:
	_backdrop()
	_quay_deck()
	box(self, Vector3(-6.9, 2.5, 0), Vector3(0.35, 5.0, 3.3), STONE, true)
	box(self, Vector3(38.9, 2.5, 0), Vector3(0.35, 5.0, 3.3), STONE, true)
	for x in [1.2, 17.4]:
		doors.append(_door(x))
	lean_doors.assign(doors)
	escape_gate = _door(32.0, true)
	_walkway(3.45, 0.68, 1.45)
	_walkway(8.75, 1.82, 7.4)
	_walkway(26.9, 1.04, 4.2)
	_fixture(6.35, 3.48, 4.45)
	_fixture(12.9, 3.0, 3.05)
	_fixture(21.45, 2.88, 4.7, -2.03)
	_fixture(28.1, 3.43, 3.55)
	for x in [-4.3, -3.25, 3.7, 10.7, 15.2, 19.0, 26.1, 34.5, 36.2]:
		var barrel := Barrel.instantiate() as Node3D
		add_child(barrel)
		barrel.position = Vector3(x, 1.04 if x == 26.1 else 0.0, -1.73)
		barrel.scale *= 0.8
		barrel.rotation.y = x * 2.0
	for x in [-4.8, 14.35, 35.35]:
		var arch := Arch.instantiate() as Node3D
		add_child(arch)
		arch.position = Vector3(x - 1.0, 0.04, -2.2)
	for x in [-4.8, -2.8, 15.1, 35.5, 37.5]:
		var rail := Rail.instantiate() as Node3D
		add_child(rail)
		rail.position = Vector3(x, 0, -1.82)
	_sign(Vector3(-1.92, 2.11, -1.9), "SERVICE DOCK")
	_sign(Vector3(8.6, 2.91, -2.23), "INSPECTION CATWALK")
	_sign(Vector3(15.1, 2.31, -1.55), "PUMP HOUSE")
	_sign(Vector3(26.9, 2.60, -1.52), "FLOODGATE WINCH")
	_sign(Vector3(35.3, 2.32, -0.85), "EAST QUAY")
	_build_winch()
	_build_slingshot()


func signal_gate_open() -> void:
	beacon.material_override = _material(PAPER, true)
	var turn := create_tween().set_parallel()
	turn.tween_property(_wheel, "rotation:z", -PI * 0.65, 0.26)
	turn.tween_property(_indicator, "rotation:z", 0.0, 0.26)


func show_slingshot(at: Vector3, direction: Vector3, duration: float) -> void:
	slingshot.position = at + Vector3.FORWARD * -0.14
	slingshot.scale.x = signf(direction.x) if absf(direction.x) > 0.01 else 1.0
	slingshot.rotation.z = atan2(direction.y, absf(direction.x)) * slingshot.scale.x * 0.65
	slingshot.show()
	get_tree().create_timer(duration, false).timeout.connect(slingshot.hide)


func _build_slingshot() -> void:
	slingshot = Node3D.new()
	add_child(slingshot)
	var walnut := Color("b68156")
	box(slingshot, Vector3(-0.075, -0.15, 0), Vector3(0.065, 0.28, 0.065), walnut, false, true).rotation.z = -0.33
	box(slingshot, Vector3(-0.085, 0.048, 0), Vector3(0.038, 0.16, 0.055), walnut, false, true).rotation.z = 0.49
	box(slingshot, Vector3(0.004, 0.052, 0), Vector3(0.04, 0.17, 0.055), walnut, false, true).rotation.z = -0.5
	box(slingshot, Vector3(-0.036, 0.11, 0), Vector3(0.15, 0.017, 0.03), GOLD, false, true)
	slingshot.hide()


func _backdrop() -> void:
	var shore := Color("0c0b09")
	var horizon := Color("191815")
	var water := Color("34302a")
	box(self, Vector3(16, -0.94, -29), Vector3(220, 0.28, 170), water, false, true)
	for i in 32:
		var x := fposmod(i * 13.79, 65.0) - 14.0
		var z := -18.0 + fposmod(i * 3.13, 23.0)
		box(self, Vector3(x, -0.797, z), Vector3(0.6 + fposmod(i * 0.63, 2.6), 0.008, 0.028), Color("1d1b17"), false, true)
	for i in 20:
		var height := 0.8 + fposmod(i * 1.19, 2.45)
		var x := i * 3.8 - 23.0
		box(self, Vector3(x, height * 0.5 - 0.87, -17.5), Vector3(4.1, height, 1.5), horizon, false, true)
		if i % 3 == 1:
			_roof(x, height - 0.87, -17.5, 4.2, 1.6, 0.52, horizon, true)
	for x: float in [-6.0, 14.4, 35.7, 49.0]:
		box(self, Vector3(x, -0.48, -11.9), Vector3(5.5, 0.50, 0.4), shore, false, true)
		_beam(self, Vector3(x - 0.9, -0.4, -11.8), Vector3(x - 0.9, 2.67, -11.8), 0.16, shore, true)
		_beam(self, Vector3(x - 0.9, 2.67, -11.8), Vector3(x + 1.7, 2.67, -11.8), 0.115, shore, true)
		_beam(self, Vector3(x - 0.9, 1.75, -11.8), Vector3(x + 0.3, 2.67, -11.8), 0.08, shore, true)
		_beam(self, Vector3(x + 1.41, 2.67, -11.8), Vector3(x + 1.41, 1.25, -11.8), 0.026, shore, true)
	var moon := MeshInstance3D.new()
	var disc := SphereMesh.new()
	disc.radius = 0.39
	disc.height = 0.78
	moon.mesh = disc
	moon.material_override = _material(Color("cbc3a9"), true)
	moon.position = Vector3(-2.7, 1.83, -19.0)
	add_child(moon)
	_warehouse()
	_pump_house()


func _quay_deck() -> void:
	box(self, Vector3(16, -0.35, -0.35), Vector3(46, 0.7, 4.8), QUAY_DARK, true)
	# Narrow joints can break through a lamp pool. The deck's collision remains one box.
	for i in 29:
		var x := -6.2 + i * 1.58
		var z_seam := -0.68 if i % 2 == 0 else 0.39
		box(self, Vector3(x, 0.004, -1.37 + z_seam * 0.5),
			Vector3(1.555, 0.012, 2.71 + z_seam), STONE)
		box(self, Vector3(x, 0.004, 1.025 + z_seam * 0.5),
			Vector3(1.555, 0.012, 2.02 - z_seam), STONE)
		box(self, Vector3(x - 0.26 * (i % 2), -0.52, 2.05), Vector3(1.53, 0.28, 0.075), METAL)
	box(self, Vector3(16, -0.18, 2.02), Vector3(46, 0.16, 0.11), TRIM)


func _warehouse() -> void:
	var wall := Color("504538")
	var roof := Color("514a3f")
	box(self, Vector3(6.85, 2.31, -2.64), Vector3(12.3, 4.64, 0.35), wall)
	box(self, Vector3(6.85, 4.70, -0.75), Vector3(12.75, 0.29, 4.1), roof)
	_roof(6.85, 4.84, -0.75, 12.75, 4.10, 1.02, roof)
	for x: float in [1.65, 4.52, 8.70, 12.55]:
		box(self, Vector3(x, 2.28, -2.43), Vector3(0.19, 4.56, 0.19), TRIM)
	for x: float in [4.94, 7.75, 11.16]:
		_window(x, 3.67, 0.42, 0.74)
	for y: float in [0.46, 0.86, 1.26, 2.27, 2.67, 3.07, 4.13]:
		box(self, Vector3(6.85, y, -2.457), Vector3(12.3, 0.016, 0.013), QUAY_DARK)
	for span: Vector2 in [Vector2(1.42, 4.48), Vector2(4.72, 8.55), Vector2(8.84, 12.50)]:
		box(self, Vector3((span.x + span.y) * 0.5, 0.55, -2.448),
			Vector3(span.y - span.x, 1.10, 0.027), EDGE, false, true)
	# Recessed loading panels give Rook a middle value behind the unlit catwalk.
	for x: float in [6.28, 8.76, 11.24]:
		box(self, Vector3(x, 2.61, -2.448), Vector3(2.34, 1.37, 0.03), EDGE, false, true)
		box(self, Vector3(x, 2.18, -2.426), Vector3(2.37, 0.045, 0.035), QUAY_DARK)


func _pump_house() -> void:
	var masonry := Color("65594a")
	box(self, Vector3(24.45, 2.58, -2.69), Vector3(14.7, 5.16, 0.37), masonry)
	box(self, Vector3(24.45, 5.11, -0.96), Vector3(15.0, 0.31, 3.85), METAL)
	box(self, Vector3(22.10, 6.22, -2.43), Vector3(2.95, 2.20, 1.74), masonry)
	_roof(22.10, 7.29, -2.43, 3.13, 1.93, 0.59, METAL)
	for x: float in [17.78, 24.65, 31.46]:
		box(self, Vector3(x, 2.56, -2.42), Vector3(0.36, 5.10, 0.27), TRIM)
	for x: float in [19.83, 20.68, 22.95, 23.83, 29.95]:
		_window(x, 3.92, 0.51, 0.86)
	for y: float in [1.46, 1.89, 2.35, 3.38, 4.46]:
		box(self, Vector3(24.45, y, -2.495), Vector3(14.7, 0.022, 0.023), TRIM)
	# A low damp course silhouettes the Hound when he leaves the walking lane.
	box(self, Vector3(21.60, 0.58, -2.485), Vector3(6.28, 1.16, 0.028), EDGE, false, true)
	for x: float in [19.02, 20.42, 22.26, 23.63]:
		box(self, Vector3(x, 0.31, -2.464), Vector3(0.029, 0.62, 0.016), Color("29241e"), false, true)
	_beam(self, Vector3(23.14, 2.66, -2.38), Vector3(24.43, 2.66, -2.38), 0.17, METAL)
	_beam(self, Vector3(24.43, 2.66, -2.38), Vector3(24.43, 4.81, -2.38), 0.17, METAL)
	_beam(self, Vector3(24.43, 4.81, -2.38), Vector3(26.30, 4.81, -2.38), 0.17, METAL)
	box(self, Vector3(27.03, 1.86, -2.469), Vector3(2.81, 1.51, 0.035), EDGE, false, true)
	box(self, Vector3(27.03, 2.63, -2.453), Vector3(2.98, 0.07, 0.09), METAL)
	for x: float in [25.58, 28.48]:
		box(self, Vector3(x, 1.86, -2.45), Vector3(0.15, 1.55, 0.11), METAL)


func _roof(x: float, y: float, z: float, width: float, depth: float, rise: float,
		tint: Color, unlit := false) -> void:
	var slope_length := Vector2(depth * 0.5, rise).length()
	var slope := atan2(rise, depth * 0.5)
	for side: float in [-1.0, 1.0]:
		var roof := box(self, Vector3(x, y + rise * 0.5, z + side * depth * 0.25),
			Vector3(width, 0.14, slope_length), tint, false, unlit)
		roof.rotation.x = side * slope


func _window(x: float, y: float, width: float, height: float) -> void:
	box(self, Vector3(x, y, -2.42), Vector3(width, height, 0.067), METAL)
	box(self, Vector3(x, y, -2.38), Vector3(width - 0.09, height - 0.12, 0.031), Color("56504a"), false, true)
	box(self, Vector3(x, y - 0.06, -2.347), Vector3(width, 0.043, 0.035), METAL)


func _beam(parent: Node3D, from: Vector3, to: Vector3, thickness: float,
		tint: Color, unlit := false) -> void:
	var part := box(parent, (from + to) * 0.5,
		Vector3(thickness, from.distance_to(to), thickness), tint, false, unlit)
	part.rotation.z = atan2(from.x - to.x, to.y - from.y)


func _door(x: float, gate := false) -> Node3D:
	var door := Door.new()
	door.name = "Floodgate" if gate else "LeanDoor"
	door.opens_on_lean = not gate
	door.position.x = x
	for z in [-1.48, 1.48]:
		var jamb_width := 0.25 if z > 0.0 else 0.55
		box(door, Vector3(0, 1.13, z), Vector3(jamb_width, 2.26, 0.24), METAL)
		box(door, Vector3(-jamb_width * 0.4, 1.14, z + 0.08), Vector3(0.045, 2.22, 0.10), EDGE, false, true)
	box(door, Vector3(0, 2.24, 0), Vector3(0.69, 0.25, 3.17), TRIM)
	box(door, Vector3(0, 3.42, 0), Vector3(0.38, 2.12, 2.96), STONE, true)
	var panel := StaticBody3D.new()
	panel.name = "Panel"
	door.add_child(panel)
	box(panel, Vector3(0, 1.03, 0), Vector3(0.24, 2.06, 2.9), METAL)
	_shape(panel, Vector3(0, 1.12, 0), Vector3(0.24, 2.35, 2.9))
	for i in 6:
		box(panel, Vector3(0, 0.24 + i * 0.3, 0), Vector3(0.26, 0.027, 2.93), TRIM)
	if gate:
		box(panel, Vector3(0, 0.98, 1.438), Vector3(0.35, 2.02, 0.055), METAL)
		box(panel, Vector3(0, 0.06, 1.64), Vector3(0.45, 0.09, 0.04), GOLD, false, true)
	else:
		box(panel, Vector3(0, 1.24, 1.49), Vector3(0.16, 0.07, 0.036), EDGE, false, true)
	add_child(door)
	return door


func _walkway(x: float, height: float, width: float) -> void:
	box(self, Vector3(x, height - 0.08, -0.12), Vector3(width, 0.16, 2.25), QUAY_DARK, true)
	var board_count := ceili(width / 0.43)
	var board_width := width / board_count
	for i in board_count:
		var board_x := x - width * 0.5 + board_width * (i + 0.5)
		box(self, Vector3(board_x, height - 0.02, -0.12), Vector3(board_width - 0.014, 0.043, 2.24), WOOD)
	box(self, Vector3(x, height - 0.12, 1.025), Vector3(width, 0.21, 0.13), TRIM)
	box(self, Vector3(x, height - 0.055, 1.097), Vector3(width, 0.065, 0.018), EDGE, false, true)
	box(self, Vector3(x, height + 0.55, -1.25), Vector3(width, 0.075, 0.1), METAL)
	for i in int(width / 0.7) + 1:
		var post_x := x - width * 0.5 + minf(width - 0.08, 0.08 + i * 0.7)
		box(self, Vector3(post_x, height + 0.27, -1.25), Vector3(0.065, 0.55, 0.10), METAL)
	for side: float in [-1.0, 1.0]:
		var post_x := x + side * (width * 0.5 - 0.22)
		box(self, Vector3(post_x, height * 0.5, -1.05), Vector3(0.14, height, 0.17), METAL)
		_beam(self, Vector3(post_x, height * 0.34, -1.05),
			Vector3(post_x - side * minf(width * 0.3, 0.78), height - 0.10, -1.05), 0.13, METAL)


func _fixture(x: float, height: float, reach: float, depth := 0.0) -> void:
	var lamp := StaticBody3D.new()
	lamp.name = "BreakableLamp"
	lamp.position = Vector3(x, height, depth)
	lamp.collision_layer = 8
	lamp.collision_mask = 0
	add_child(lamp)
	_shape(lamp, Vector3.ZERO, Vector3(0.52, 0.45, 0.5))
	var bulb := box(lamp, Vector3.ZERO, Vector3(0.33, 0.28, 0.31), PAPER, false, true)
	bulb.name = "Bulb"
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box(lamp, Vector3(0, 0.19, 0), Vector3(0.49, 0.10, 0.48), METAL)
	box(lamp, Vector3(0, -0.16, 0), Vector3(0.38, 0.052, 0.36), METAL).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		var frame := box(lamp, Vector3(side * 0.14, 0, 0.168), Vector3(0.031, 0.34, 0.024), METAL, false, true)
		frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box(lamp, Vector3(0, (4.65 - height) * 0.5 + 0.10, 0), Vector3(0.06, 4.65 - height - 0.20, 0.06), TRIM)
	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = PAPER
	light.light_energy = 4.2
	light.omni_range = reach
	light.omni_attenuation = 1.05
	light.shadow_enabled = true
	light.set_meta("stealth_strength", 0.52)
	lamp.add_child(light)
	light.add_to_group("stealth_lights")
	lamps.append(lamp)


func _build_winch() -> void:
	winch = Node3D.new()
	winch.position = Vector3(26.9, 1.04, 0)
	add_child(winch)
	box(winch, Vector3(0, 0.38, -0.64), Vector3(0.72, 0.76, 0.52), METAL)
	box(winch, Vector3(0, 0.11, -0.57), Vector3(0.94, 0.22, 0.53), TRIM)
	_wheel = Node3D.new()
	_wheel.position = Vector3(0.22, 0.68, -0.34)
	winch.add_child(_wheel)
	var wheel := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.23
	ring.outer_radius = 0.30
	wheel.mesh = ring
	wheel.material_override = _material(GOLD, true)
	wheel.rotation.x = PI * 0.5
	_wheel.add_child(wheel)
	for i in 3:
		var radius := Vector2(0.0, 0.27).rotated(i * TAU / 3.0)
		_beam(_wheel, Vector3.ZERO, Vector3(radius.x, radius.y, 0), 0.046, GOLD, true)
	box(_wheel, Vector3(0.0, 0.28, 0.052), Vector3(0.067, 0.075, 0.115), METAL)
	_indicator = Node3D.new()
	_indicator.position = Vector3(0.70, 0.84, -0.58)
	_indicator.rotation.z = PI * 0.5
	winch.add_child(_indicator)
	box(winch, Vector3(0.70, 0.64, -0.63), Vector3(0.095, 0.46, 0.10), METAL)
	beacon = box(_indicator, Vector3(0, 0.13, 0.02), Vector3(0.093, 0.32, 0.086), EDGE, false, true)


func _sign(at: Vector3, content: String) -> void:
	box(self, at - Vector3(0, 0, 0.045), Vector3(maxf(1.16, content.length() * 0.10), 0.31, 0.06), QUAY_DARK)
	var sign_label := Label3D.new()
	sign_label.text = content
	sign_label.font = LETTERING
	sign_label.position = at
	sign_label.font_size = 40
	sign_label.pixel_size = 0.0038
	sign_label.modulate = Color("a99e86")
	sign_label.outline_size = 0
	add_child(sign_label)


func box(parent: Node3D, at: Vector3, size: Vector3, tint: Color, solid := false, unlit := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.material_override = _material(tint, unlit)
	part.position = at
	if solid:
		var body := StaticBody3D.new()
		parent.add_child(body)
		_shape(body, at, size)
	parent.add_child(part)
	return part


func _shape(body: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = at
	body.add_child(collider)


func _material(tint: Color, unlit: bool) -> StandardMaterial3D:
	var key := Vector2i(tint.to_rgba32(), int(unlit))
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.roughness = 0.83
		if unlit:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = material
	return _materials[key]
