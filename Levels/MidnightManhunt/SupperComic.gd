extends Control
## The door opens onto two pages, with each panel revealed on a new advance.

const INK := Color("201d26")
const PAPER := Color("d9c6a3")
const CARD := Color("f1e2c0")
const TITLE_INK := Color("583e42")
const SPEECH_INK := preload("res://Levels/MidnightManhunt/SupperArt/speech_ink.gdshader")
const FONT := preload("res://UI/Fonts/ROOK-BLOCK.otf")
const PANELS := [
	preload("res://Levels/MidnightManhunt/SupperArt/at-the-door.svg"),
	preload("res://Levels/MidnightManhunt/SupperArt/places-set.svg"),
	preload("res://Levels/MidnightManhunt/SupperArt/on-the-table.svg"),
	preload("res://Levels/MidnightManhunt/SupperArt/midnight.svg"),
]
const LINES := [
	[
		["JR", "PA! I got a straggler."],
		["PA", "Well bring him down, I’ve got and made too much soup, I have."],
	],
	[
		["PA", "Still a bit hot out there. I won’t ask — yuve done but…"],
		["JR", "Do you know uncle Rhett?"],
	],
	[
		["ROOK", "You’ve saved me, I owe you some context. I only stole somethin’, not something that would be missed either."],
		["ROOK", "It was for a forgery. Seals go missing all the time. But someone set a fire and the constable thinks it me. Not like I am in any position to correct the record either."],
	],
	[
		["ROOK", "Do you always eat dinner at midnight?"],
	],
]

var panel := -1
var controller := false:
	set(value):
		controller = value
		if _advance_hint != null:
			_update_hint()

var _columns: HBoxContainer
var _advance_hint: Label
var _dialogue_ink := _ink_material(INK)
var _speaker_ink := _ink_material(TITLE_INK)
var _hint_ink := _ink_material(PAPER)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop := ColorRect.new()
	backdrop.color = INK
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_columns = HBoxContainer.new()
	_columns.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_columns)
	_advance_hint = Label.new()
	add_child(_advance_hint)
	_advance_hint.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	_advance_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_advance_hint.material = _hint_ink
	_advance_hint.add_theme_font_override("font", FONT)
	resized.connect(_layout)
	_layout()
	hide()


func begin(using_controller: bool) -> void:
	controller = using_controller
	panel = -1
	show()
	advance()


func advance() -> bool:
	if panel >= PANELS.size() - 1:
		return false
	panel += 1
	_show_page()
	_update_hint()
	return true


func _layout() -> void:
	if _columns == null:
		return
	var margin := roundf(size.x * 0.055)
	_columns.offset_left = margin
	_columns.offset_right = -margin
	_columns.offset_top = size.y * 0.065
	_columns.offset_bottom = -size.y * 0.105
	_columns.add_theme_constant_override("separation", int(margin * 0.35))
	_advance_hint.offset_left = -size.x * 0.6
	_advance_hint.offset_right = -margin
	_advance_hint.offset_top = -size.y * 0.085
	_advance_hint.offset_bottom = -size.y * 0.025
	_advance_hint.add_theme_font_size_override("font_size", maxi(12, roundi(size.x * 0.015)))
	if panel >= 0:
		_show_page()


func _show_page() -> void:
	var first := panel - (panel % 2)
	for child in _columns.get_children():
		_columns.remove_child(child)
		child.queue_free()
	for index in range(first, first + 2):
		_add_panel(index)


func _add_panel(index: int) -> void:
	var frame := PanelContainer.new()
	var unit := maxf(0.65, size.x / 1440.0)
	frame.size_flags_horizontal = SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", _panel_style(PAPER, roundi(8 * unit), roundi(2 * unit)))
	_columns.add_child(frame)
	if index > panel:
		frame.add_theme_stylebox_override("panel", _panel_style(Color("322d33"), 0, 0))
		return
	var interior := VBoxContainer.new()
	interior.add_theme_constant_override("separation", roundi(12 * unit))
	frame.add_child(interior)
	var art := TextureRect.new()
	art.texture = PANELS[index]
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.size_flags_vertical = SIZE_EXPAND_FILL
	interior.add_child(art)
	for line: Array in LINES[index]:
		_add_dialogue(interior, line[0], line[1], unit)


func _add_dialogue(interior: VBoxContainer, speaker: String, line: String, unit: float) -> void:
	var bubble := PanelContainer.new()
	var style := _panel_style(CARD, roundi(10 * unit), roundi(1.5 * unit))
	style.set_corner_radius_all(roundi(11 * unit))
	bubble.add_theme_stylebox_override("panel", style)
	interior.add_child(bubble)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(14 * unit))
	bubble.add_child(row)
	var name_label := _label(speaker, _speaker_ink, roundi(20 * unit))
	name_label.custom_minimum_size.x = 62 * unit
	row.add_child(name_label)
	var dialogue := _label(line, _dialogue_ink, roundi(24 * unit))
	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(dialogue)


func _update_hint() -> void:
	var control := "Cross" if controller else "Space"
	var action := "Leave comic" if panel == PANELS.size() - 1 else "Next panel"
	_advance_hint.text = control + "   " + action


func _label(text: String, material: ShaderMaterial, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.material = material
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _ink_material(ink: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SPEECH_INK
	material.set_shader_parameter("ink", ink)
	return material


func _panel_style(tone: Color, inset: int, stroke: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tone
	style.border_color = INK
	style.set_border_width_all(stroke)
	for edge in [SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM, SIDE_LEFT]:
		style.set_content_margin(edge, inset)
	return style
