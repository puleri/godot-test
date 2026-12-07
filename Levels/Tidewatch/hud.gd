extends CanvasLayer

const STYLED_HUD := preload("res://UI/StyledHUD.tscn")
const SCORE_FONT := preload("res://UI/Fonts/ROOK-BLOCK.otf")
const INK := Color("171613")
const CREAM := Color("f1e6cc")
const MUTED := Color("c4b9a1")
const GOLD := Color("e2c590")
const SCORE_POSITION := Vector2(28, 24)
const SHUTTER_APPROACH_HINT := "Lean to peek     E / Circle   Open shutter"

var score := 0
var _eye: AlertEye
var _score_value: Label
var _score_award: VBoxContainer
var _score_reason: Label
var _score_delta: Label
var _award_tween: Tween
var _interaction_panel: PanelContainer
var _interaction_hint: Label
var _result: PanelContainer
var _result_title: Label
var _result_detail: Label
var _result_restart: Label


func _ready() -> void:
	layer = 5
	var styled_hud := STYLED_HUD.instantiate()
	styled_hud.layer = layer
	add_child(styled_hud)
	_eye = styled_hud.get_node("Control/EyeAnchor/AlertEye")
	_eye.texture_progress_bar.tint_under.a = 0.38

	_build_score()
	_build_interaction_hint()

	_result = _panel()
	add_child(_result)
	_result.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_result.offset_left = -275
	_result.offset_right = 275
	_result.offset_top = -241
	_result.offset_bottom = -103
	var result_lines := VBoxContainer.new()
	result_lines.alignment = BoxContainer.ALIGNMENT_CENTER
	result_lines.add_theme_constant_override("separation", 10)
	_result.add_child(result_lines)
	_result_title = _label("", 35, CREAM)
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_lines.add_child(_result_title)
	_result_detail = _label("", 20, MUTED)
	_result_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_lines.add_child(_result_detail)
	_result_restart = _label("R   RESTART", 16, GOLD)
	_result_restart.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_lines.add_child(_result_restart)
	_result.hide()


func _build_score() -> void:
	var lines := VBoxContainer.new()
	lines.name = "ScoreTracker"
	lines.position = SCORE_POSITION
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", -2)
	add_child(lines)
	lines.add_child(_score_label("SCORE", 18))
	_score_value = _score_label(str(score), 42)
	lines.add_child(_score_value)

	_score_award = VBoxContainer.new()
	_score_award.name = "ScoreAward"
	_score_award.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_score_award.add_theme_constant_override("separation", 1)
	add_child(_score_award)
	_score_reason = _score_label("", 20)
	_score_delta = _score_label("", 31)
	_score_award.add_child(_score_reason)
	_score_award.add_child(_score_delta)
	_score_award.hide()


func _score_label(content: String, pixels: int) -> Label:
	# Rook Block embeds the eye and coin's paper tint in its color glyphs.
	var label := _label(content, pixels, Color.WHITE)
	label.add_theme_font_override("font", SCORE_FONT)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 4)
	return label


func _build_interaction_hint() -> void:
	var placement := CenterContainer.new()
	placement.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(placement)
	placement.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	placement.offset_top = -105
	placement.offset_bottom = -31
	_interaction_panel = _panel()
	placement.add_child(_interaction_panel)
	_interaction_hint = _label("", 21, CREAM)
	_interaction_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interaction_panel.add_child(_interaction_hint)
	_interaction_panel.hide()
	_warm_shutter_hint()


func _warm_shutter_hint() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# Rook Block rasterizes its color glyphs on first draw at each viewport scale.
	# Fill that cache during HUD setup using a canvas item that is never displayed.
	var canvas := RenderingServer.canvas_item_create()
	var font := _interaction_hint.get_theme_font("font")
	font.draw_string(
		canvas, Vector2.ZERO, SHUTTER_APPROACH_HINT, HORIZONTAL_ALIGNMENT_LEFT, -1,
		_interaction_hint.get_theme_font_size("font_size"), CREAM,
		TextServer.JUSTIFICATION_KASHIDA | TextServer.JUSTIFICATION_WORD_BOUND,
		TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, get_viewport().get_oversampling()
	)
	RenderingServer.free_rid(canvas)


func add_score(points: int, reason: String) -> void:
	score += points
	_score_value.text = str(score)
	_score_reason.text = reason
	_score_delta.text = "+%d" % points
	if _award_tween != null:
		_award_tween.kill()
	var start := SCORE_POSITION + Vector2(0, 86)
	_score_award.position = start
	_score_award.modulate.a = 1.0
	_score_award.show()
	_award_tween = create_tween()
	_award_tween.tween_interval(0.65)
	_award_tween.tween_property(_score_award, "position:y", start.y - 14, 0.55)
	_award_tween.parallel().tween_property(_score_award, "modulate:a", 0.0, 0.55)
	_award_tween.tween_callback(_score_award.hide)


func set_interaction_hint(message: String) -> void:
	_interaction_hint.text = message
	_interaction_panel.visible = not message.is_empty() and not _result.visible


func update_display(sensor: StealthExposureSensor, concealed := false) -> void:
	_eye.location_hidden = concealed or sensor.exposure <= sensor.hidden_threshold


func show_result(title: String, detail: String, restart_hint := "R   RESTART") -> void:
	if _result.visible:
		return
	_eye.freeze()
	_interaction_panel.hide()
	_result_title.text = title
	_result_detail.text = detail
	_result_restart.text = restart_hint
	_result.show()


func _label(content: String, pixels: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", pixels)
	return label


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(INK, 0.95)
	style.border_color = Color("9a8157")
	style.border_width_left = 2
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	return panel
