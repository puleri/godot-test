extends Node

enum Target { LEDGER, CHART, CHEST }

const ACTIONS := ["Read the dining ledger", "Read the berth chart", "Examine the dispatch chest"]
const INSCRIPTIONS := [
	"DINING LEDGER  /  Dispatch copies are filed by INSPECTION BERTH and CARGO MARK. Tonight’s sealed case was inspected aboard the lighter. Mark: crescent and two dots.",
	"BERTH CHART  /  Tonight’s change: the lighter has moved from the west steps to the crane berth. The outbound merchant is still at the far berth.",
	"SIGNED RECEIPT  /  Transfer the sealed case to the purser after loading. Leave it off the manifest. — Shipmaster",
]
const BERTHS := ["West steps", "Far berth", "Crane berth", "Fish steps"]
const WOOD_GRAIN := preload("res://Materials/TheLastBarrel/quarter_sawn_oak.png")
const MARK_SYMBOLS := ["◆", "▲", "☾", "☾ ••"]
const MARKS := ["Diamond", "Triangle", "Crescent", "Crescent and two dots"]

var opened := false
var _anchors: Array[Node3D] = []
var _drawer: Node3D
var _selector_text: Array[Label3D] = []
var _selector_plates: Array[StandardMaterial3D] = []
var _drawer_motion: Tween
var _receipt_ink: Label3D
var _receipt: MeshInstance3D
var _latch_sound: AudioStreamPlayer3D
var _ring := 0
var _settings := Vector2i.ZERO
var _latch_rejected := false


func setup(office: Node3D) -> void:
	var ledger := office.get_node("DiningRoom/Ledger") as MeshInstance3D
	var chart := office.get_node("SleepingRoom/SeaChart") as MeshInstance3D
	var chest := office.get_node("SleepingRoom/Chest") as MeshInstance3D
	_anchors = [ledger, chart, chest]
	_part(ledger, "Ledger pages", Vector3(0, 0.047, 0), Vector3(0.39, 0.017, 0.28), _finish(Color("dbc89e")))
	_part(chart, "Berth correction", Vector3(0.28, -0.13, 0.025), Vector3(0.42, 0.24, 0.02), _finish(Color("dbc89e")))

	var ledger_ink := _letter(ledger, Vector3(0, 0.058, 0), 0.00065, Color("39291d"), ledger.layers)
	ledger_ink.rotation.x = -PI * 0.5
	ledger_ink.text = "LIGHTER\n☾ ••"
	var chart_ink := _letter(chart, Vector3(0.28, -0.13, 0.047), 0.00075, Color("553a29"), chart.layers)
	chart_ink.text = "WEST STEPS\nCRANE BERTH"
	var correction := _part(chart, "Crossed out berth", Vector3(0.28, -0.115, 0.049), Vector3(0.25, 0.008, 0.006), _finish(Color("8c4534")))
	correction.rotation.z = 0.06
	for x in [-0.48, 0.48]:
		_part(chart, "Chart pin", Vector3(x, 0.26, 0.025), Vector3(0.035, 0.035, 0.02), _finish(Color("b68a49"), 0.4, 0.5))
	_build_chest(chest)
	_add_quarters_details(office)


func _add_quarters_details(office: Node3D) -> void:
	var ink := _finish(Color("553a29"))
	var brass := _finish(Color("b68a49"), 0.42, 0.55)
	var parchment := _finish(Color("d6c3a0"))
	var upper := office.get_node("UpperFloor")
	_expand_upper_floor(office)
	for obstruction in ["FoldingScreen", "ChartRack", "ChartRackWing"]:
		upper.get_node(obstruction).queue_free()
	var furniture := Node3D.new()
	furniture.name = "BedroomOfficeFurniture"
	upper.add_child(furniture)
	var wood := _finish(Color("79523b"), 0.7, 0.0, WOOD_GRAIN)
	var linen := _finish(Color("8b9189"))
	var bedding := _finish(Color("c9bca0"))
	var room_layers := 1 << 17
	var pieces := [
		["Writing desk", Vector3(-16.35, 3.20, -2.70), Vector3(0.8, 0.8, 2.0), wood],
		["Sonnet pages", Vector3(-16.25, 3.62, -2.70), Vector3(0.42, 0.025, 0.52), parchment],
		["Bed frame", Vector3(-15.30, 3.10, 2.55), Vector3(2.1, 0.55, 2.45), wood],
		["Mattress", Vector3(-15.30, 3.42, 2.55), Vector3(1.96, 0.18, 2.30), linen],
		["Pillow", Vector3(-15.30, 3.55, 3.40), Vector3(1.0, 0.14, 0.42), bedding],
		["Bedside table", Vector3(-13.72, 3.12, 3.63), Vector3(0.55, 0.64, 0.55), wood],
		["Lamp base", Vector3(-13.72, 3.47, 3.63), Vector3(0.24, 0.06, 0.24), brass],
		["Lamp shade", Vector3(-13.72, 3.70, 3.63), Vector3(0.34, 0.29, 0.34), parchment],
	]
	for piece in pieces:
		var visual := _part(furniture, piece[0], piece[1], piece[2], piece[3])
		visual.layers = room_layers
	var bed_body := StaticBody3D.new()
	bed_body.name = "BedCollision"
	bed_body.position = Vector3(-15.30, 3.10, 2.55)
	var bed_shape := CollisionShape3D.new()
	var bed_box := BoxShape3D.new()
	bed_box.size = Vector3(2.1, 0.55, 2.45)
	bed_shape.shape = bed_box
	bed_body.add_child(bed_shape)
	furniture.add_child(bed_body)
	var desk_body := StaticBody3D.new()
	desk_body.name = "WritingDeskCollision"
	desk_body.position = Vector3(-16.35, 3.20, -2.70)
	var desk_shape := CollisionShape3D.new()
	var desk_box := BoxShape3D.new()
	desk_box.size = Vector3(0.8, 0.8, 2.0)
	desk_shape.shape = desk_box
	desk_body.add_child(desk_shape)
	furniture.add_child(desk_body)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-13.72, 3.75, 3.63)
	lamp.light_color = Color("ffd39a")
	lamp.light_energy = 0.8
	lamp.omni_range = 3.4
	lamp.light_cull_mask = room_layers
	furniture.add_child(lamp)
	var page := upper.get_node("ReplacedPage") as MeshInstance3D
	var writing := _letter(page, Vector3(0, 0.006, 0), 0.00035, Color("453124"), page.layers)
	writing.rotation.x = -PI * 0.5
	writing.text = "OUTBOUND MERCHANT\n+ 1 BARREL"
	var rear := office.get_node("SleepingRoom/BackDoor/Leaf") as MeshInstance3D
	for y in [-0.8, 0.8]:
		_part(rear, "Door strap", Vector3(0, y, 0.08), Vector3(1.65, 0.075, 0.025), brass)
	var threshold := office.get_node("GroundFloor/DoorMat") as MeshInstance3D
	for x in [-0.46, 0.46]:
		_part(threshold, "Mat border", Vector3(x, 0.021, 0), Vector3(0.025, 0.008, 0.50), brass)


func _expand_upper_floor(office: Node3D) -> void:
	var upper := office.get_node("UpperFloor") as Node3D
	var wall := upper.get_node("UpperWestWall") as Node3D
	wall.position.x = -17.05
	var bookcase := upper.get_node("Bookcase") as Node3D
	bookcase.position.x = -16.70
	for child in upper.get_children():
		if child.name.begins_with("LedgerVolume"):
			child.position.x -= 4.87
	var extension := Node3D.new()
	extension.name = "BedroomExtension"
	upper.add_child(extension)
	var wood := _finish(Color("79523b"), 0.7, 0.0, WOOD_GRAIN)
	var plaster := _finish(Color("62544a"))
	_solid_extension(extension, "Bedroom floor", Vector3(-14.85, 2.70, 0.05), Vector3(4.5, 0.2, 8.5), wood)
	var original_rear := upper.get_node("UpperRearWall") as MeshInstance3D
	var rear_edge := original_rear.position.x - (original_rear.mesh as BoxMesh).size.x * 0.5
	var extension_west := -17.095
	var rear_width := rear_edge - extension_west
	_solid_extension(extension, "North wall", Vector3((extension_west + rear_edge) * 0.5, 3.75, -4.32), Vector3(rear_width, 2.3, 0.27), plaster)
	_solid_extension(extension, "South wall", Vector3(-14.82, 3.75, 4.32), Vector3(4.55, 2.3, 0.27), plaster)
	# The original frontage is decorative and needs a solid boundary upstairs.
	var frontage := StaticBody3D.new()
	frontage.name = "UpperFrontBoundary"
	frontage.position = Vector3(-8.08, 4.05, 4.43)
	var front_collision := CollisionShape3D.new()
	var front_box := BoxShape3D.new()
	front_box.size = Vector3(9.10, 2.5, 0.26)
	front_collision.shape = front_box
	frontage.add_child(front_collision)
	upper.add_child(frontage)
	var facade := office.get_node("WestExterior")
	for roof_name in ["WingSlateRoof", "WingSlateRoof2"]:
		var roof := facade.get_node(roof_name) as MeshInstance3D
		var roof_mesh := roof.mesh.duplicate() as BoxMesh
		roof_mesh.size.x -= 4.5
		roof.mesh = roof_mesh
		roof.position.x -= 2.25
	for side in [-1, 1]:
		var roof := _part(facade, "Raised bedroom roof", Vector3(-14.82, 5.86, 2.32 * side), Vector3(4.55, 0.19, 4.88), _finish(Color("283546")))
		roof.rotation.x = 0.24 * side
		roof.layers = 1


func _solid_extension(parent: Node3D, part_name: String, at: Vector3, size: Vector3, material: StandardMaterial3D) -> void:
	var visual := _part(parent, part_name, at, size, material)
	visual.layers = 1 << 17
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	visual.add_child(body)


func _build_chest(chest: MeshInstance3D) -> void:
	# Keep the original collision and room anchor while opening a real recess in its render mesh.
	chest.mesh = null
	var oak := _finish(Color("946748"), 0.69, 0.0, WOOD_GRAIN)
	var dark_oak := _finish(Color("633e2b"), 0.76, 0.0, WOOD_GRAIN)
	var brass := _finish(Color("b68a49"), 0.42, 0.55)
	var dark_brass := _finish(Color("655033"), 0.53, 0.4)
	var felt := _finish(Color("503134"))
	_part(chest, "Top", Vector3(0, 0.354, 0), Vector3(1.44, 0.092, 0.74), oak)
	_part(chest, "Base", Vector3(0, -0.353, 0), Vector3(1.44, 0.094, 0.74), dark_oak)
	_part(chest, "Back", Vector3(0, 0, -0.31), Vector3(1.31, 0.63, 0.077), dark_oak)
	_part(chest, "Lower panel", Vector3(0, -0.19, 0.315), Vector3(1.25, 0.24, 0.07), oak)
	for x in [-0.652, 0.652]:
		_part(chest, "Stile", Vector3(x, 0, 0.318), Vector3(0.105, 0.65, 0.09), dark_oak)
		_part(chest, "Side", Vector3(x, 0, 0), Vector3(0.10, 0.63, 0.63), oak)
		_part(chest, "Corner strap", Vector3(x, 0.303, 0.369), Vector3(0.085, 0.14, 0.022), brass)
		for y in [0.26, 0.34]:
			_part(chest, "Fastener", Vector3(x, y, 0.385), Vector3.ONE * 0.019, dark_brass)

	_drawer = Node3D.new()
	_drawer.name = "DispatchDrawer"
	chest.add_child(_drawer)
	_drawer.position = Vector3(0, 0.09, 0.36)
	_part(_drawer, "Face", Vector3.ZERO, Vector3(1.19, 0.305, 0.07), oak)
	_part(_drawer, "Lining", Vector3(0, -0.121, -0.246), Vector3(1.07, 0.042, 0.50), felt)
	_part(_drawer, "Back", Vector3(0, -0.044, -0.49), Vector3(1.12, 0.15, 0.042), dark_oak)
	for x in [-0.551, 0.551]:
		_part(_drawer, "Drawer rail", Vector3(x, -0.044, -0.25), Vector3(0.04, 0.15, 0.50), dark_oak)
	for y in [0.083, -0.016]:
		_part(_drawer, "Selector mount", Vector3(0, y, 0.044), Vector3(0.84, 0.079, 0.023), dark_brass)
		var plate := brass.duplicate() as StandardMaterial3D
		_selector_plates.append(plate)
		_part(_drawer, "Selector plate", Vector3(0, y, 0.061), Vector3(0.77, 0.061, 0.016), plate)
		_selector_text.append(_letter(_drawer, Vector3(0, y, 0.071), 0.0008, Color("251b13"), chest.layers))
		for x in [-0.35, 0.35]:
			var arrow := _part(_drawer, "Turn tab", Vector3(x, y, 0.074), Vector3(0.025, 0.025, 0.012), dark_brass)
			arrow.rotation.z = PI * 0.25
	var pull := Node3D.new()
	pull.name = "DrawerPull"
	_drawer.add_child(pull)
	pull.position = Vector3(0, -0.094, 0.041)
	for x in [-0.10, 0.10]:
		_part(pull, "Pull mount", Vector3(x, 0, 0.029), Vector3(0.033, 0.048, 0.06), brass)
	_part(pull, "Pull grip", Vector3(0, -0.014, 0.061), Vector3(0.22, 0.027, 0.03), brass)

	_receipt = _part(_drawer, "SignedReceipt", Vector3(0, -0.083, -0.233), Vector3(0.56, 0.012, 0.31), _finish(Color("ead5a4")))
	_receipt.rotation.y = deg_to_rad(-7)
	_receipt_ink = _letter(_receipt, Vector3(0, 0.008, -0.011), 0.00085, Color("483023"), chest.layers)
	_receipt_ink.rotation.x = -PI * 0.5
	_receipt_ink.text = "TO THE PURSER\nOMIT FROM MANIFEST\n— Shipmaster"
	_receipt.hide()
	_latch_sound = AudioStreamPlayer3D.new()
	_latch_sound.stream = preload("res://Music/FX/knock1.mp3")
	_latch_sound.volume_db = -16.0
	_drawer.add_child(_latch_sound)
	_sync_selectors()


func chest_position() -> Vector3:
	return _anchors[Target.CHEST].global_position


func _sync_selectors() -> void:
	_selector_text[0].text = BERTHS[_settings.x].to_upper()
	_selector_text[1].text = MARK_SYMBOLS[_settings.y]
	for index in _selector_plates.size():
		_selector_plates[index].albedo_color = Color("d9b26a") if index == _ring and not opened else Color("ad8148")


func target_at(at: Vector3) -> int:
	for index in _anchors.size():
		var offset := at - _anchors[index].global_position
		if at.y < 1.25 and offset.z > 0.15 and absf(offset.x) < 0.85 and offset.z < 1.5:
			return index
	return -1


func action(target: int) -> String:
	if target == Target.CHEST and opened:
		return "Read the signed receipt"
	return ACTIONS[target]


func inscription(target: int) -> String:
	return INSCRIPTIONS[target]


func select_ring() -> void:
	_ring = 1 - _ring
	_sync_selectors()


func turn_ring(step: int) -> void:
	var options := BERTHS if _ring == 0 else MARKS
	_settings[_ring] = posmod(_settings[_ring] + step, options.size())
	_latch_rejected = false
	_sync_selectors()


func try_open() -> bool:
	if opened:
		return true
	if _drawer_motion:
		_drawer_motion.kill()
	_drawer_motion = create_tween()
	if BERTHS[_settings.x] != "Crane berth" or MARKS[_settings.y] != "Crescent and two dots":
		_latch_rejected = true
		_drawer_motion.tween_property(_drawer, "position:z", 0.386, 0.08)
		_drawer_motion.tween_property(_drawer, "position:z", 0.36, 0.11)
		return false
	_latch_sound.play()
	opened = true
	_sync_selectors()
	_receipt.show()
	_drawer_motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_drawer_motion.tween_property(_drawer, "position:z", 0.81, 0.42)
	return true


func readout(controller: bool) -> String:
	var controls := "D-pad  Select and turn   Circle  Try latch   Triangle  Back" if controller else "↑ ↓  Select ring    ← →  Turn    E  Try latch    Q  Back"
	return "%s INSPECTION BERTH   %s\n%s CARGO MARK   %s\n%s\n%s" % [
		"›" if _ring == 0 else " ", BERTHS[_settings.x],
		"›" if _ring == 1 else " ", MARKS[_settings.y],
		"The latch holds." if _latch_rejected else "Dispatch drawer",
		controls,
	]


func _finish(color: Color, roughness := 0.85, metallic := 0.0, texture: Texture2D = null) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	material.albedo_texture = texture
	return material


func _part(parent: Node3D, part_name: String, at: Vector3, size: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	visual.name = part_name
	visual.mesh = mesh
	visual.position = at
	visual.layers = _anchors[Target.CHEST].layers if not parent is MeshInstance3D else parent.layers
	parent.add_child(visual)
	return visual


func _letter(parent: Node3D, at: Vector3, pixel_size: float, ink: Color, layers: int) -> Label3D:
	var label := Label3D.new()
	label.font_size = 32
	label.pixel_size = pixel_size
	label.outline_size = 0
	label.modulate = ink
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.position = at
	label.layers = layers
	parent.add_child(label)
	return label
