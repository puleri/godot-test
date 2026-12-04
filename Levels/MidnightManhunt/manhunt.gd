extends Node3D

enum Phase { LANDING, MARKET, ALLEY, ROOFS, INVITED, SUPPER, COMPLETE }

const COMIC := preload("res://Levels/MidnightManhunt/SupperComic.tscn")
const FONT := preload("res://UI/Fonts/ROOK-BLOCK.otf")
const ROOF_FALL := 5.25

static var _retry: Dictionary = {}

@onready var player = $Player
@onready var _nav: NavigationRegion3D = $Walkable
@onready var _camera: Camera3D = $LevelCamera
@onready var _lookout: LayeredStealthGuard = $Guards/Lookout
@onready var _eye: AlertEye = $HUD/AlertEye
@onready var _door: Marker3D = $Points/SupperDoor

var phase := Phase.LANDING
var capture_count := 0
var last_captor := ""
var retry_pending := false
var completed := false
var controller := false
var respawn_on_roof := false
var _guards: Array[LayeredStealthGuard] = []
var _roof_watch: Array[LayeredStealthGuard] = []
var _supper
var _objective: Label
var _prompt: Label
var _bubbles: Array[Dictionary] = []
var _supper_open_at := 0.0
var _elapsed := 0.0


func _ready() -> void:
	get_window().content_scale_size = Vector2i(1440, 900)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	_create_hud()
	_supper = COMIC.instantiate()
	$HUD.add_child(_supper)
	for guard: LayeredStealthGuard in $Guards.get_children():
		_guards.append(guard)
		guard.player_caught.connect(_on_caught.bind(guard))
		if guard.name.begins_with("Roof"):
			_roof_watch.append(guard)
			guard.active = false
			guard.hide()
	player.noise_emitted.connect(_on_noise)
	NavigationServer3D.map_changed.connect(_on_navigation_map_changed)
	_nav.bake_navigation_mesh(false)
	if not _retry.is_empty():
		capture_count = _retry["count"]
		last_captor = _retry["captor"]
		controller = _retry["controller"]
		respawn_on_roof = _retry["roof"]
		_retry = {}
	if respawn_on_roof:
		player.global_position = $Points/RoofCheckpoint.global_position + Vector3.UP * 0.5
		player.reset_procedural_motion()
		player.snap_camera()
		_enter_roofs()
	else:
		_call(_lookout, "Signore Sherrif! Signore Sherriffeee!!", 3.15)
		_call(player, "Rats. Gobs I owe you 5 dabloons.", 3.15, 1.9)
	_update_objective()


func _on_navigation_map_changed(map: RID) -> void:
	if map != _nav.get_navigation_map():
		return
	NavigationServer3D.map_changed.disconnect(_on_navigation_map_changed)
	for guard in _guards:
		guard.navigation_ready = true


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.35):
		controller = true
	elif event is InputEventKey:
		controller = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("restart"):
		_reload(true)
	elif phase == Phase.SUPPER and event.is_action_pressed("dialogue_advance"):
		_supper.controller = controller
		if not _supper.advance():
			phase = Phase.COMPLETE
			completed = true
		get_viewport().set_input_as_handled()
	elif phase == Phase.COMPLETE and event.is_action_pressed("dialogue_advance"):
		_reload(true)
	elif _can_enter_house() and event.is_action_pressed("interact"):
		_begin_supper()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_update_bubbles()
	_update_hud()
	_prompt.text = ("Circle" if controller else "E") + "   Go inside" if _can_enter_house() else ""
	_prompt.get_parent().visible = not _prompt.text.is_empty()
	if retry_pending or phase >= Phase.SUPPER:
		return
	var at: Vector3 = player.global_position
	if at.y < -1.25 or (respawn_on_roof and at.y < ROOF_FALL):
		_fail("Rook lost his footing.")
		return
	if phase == Phase.LANDING and at.x >= -21.5:
		phase = Phase.MARKET
		_update_objective()
		_call($Guards/MarketWatch02, "Check every stall. Under the tables, too.", 3.2)
	elif phase == Phase.MARKET and at.x >= 11.7:
		phase = Phase.ALLEY
		_update_objective()
		_call($Guards/AlleySpeaker,
			"Gimme yore beads!... Oh wait. Signyores, this crow looks a lot like ze suspect the constibles are looking for. Bet we could get a fair bead for bringing ’eem in.", 6.3)
		$Guards/AlleySpeaker.raise_alarm()
		$Guards/AlleyPartner.raise_alarm()
	elif phase == Phase.ALLEY and at.y >= 4.45 and not _roof_watch[0].active:
		_call($Guards/AlleyPartner, "Constible! He’s on the fire escape!", 3.4)
		_activate_roof_watch()
	if phase == Phase.ALLEY and at.x >= 29.45 and at.y >= 7.8 and player.is_on_floor():
		_enter_roofs()
	if phase == Phase.ROOFS and at.x >= 51.25 and at.y >= 8.55:
		phase = Phase.INVITED
		_supper_open_at = _elapsed + 8.4
		_update_objective()
		_call(_door, "Hey! In here! Do not worry signore I’m no pigeon.", 3.2)
		_call(player, "It’s alright, I just need to get to that manhole and wait for the morning.", 3.4, 3.1)
		_call(_door, "It’s high tide, you’ll get sewershock.", 4.0, 6.35)


func _activate_roof_watch() -> void:
	for guard in _roof_watch:
		guard.active = true
		guard.show()


func _enter_roofs() -> void:
	phase = Phase.ROOFS
	respawn_on_roof = true
	_activate_roof_watch()
	_update_objective()


func _can_enter_house() -> bool:
	return phase == Phase.INVITED and not retry_pending and _elapsed >= _supper_open_at 		and player.is_on_floor() and player.global_position.distance_to(_door.global_position) < 1.8


func _begin_supper() -> void:
	phase = Phase.SUPPER
	player.set_interaction_locked(true)
	for guard in _guards:
		guard.active = false
	for bubble in _bubbles:
		bubble["panel"].queue_free()
	_bubbles.clear()
	_objective.get_parent().hide()
	_eye.hide()
	_supper.begin(controller)


func _on_noise(at: Vector3, radius: float, kind: String) -> void:
	if retry_pending or phase >= Phase.SUPPER:
		return
	for guard in _guards:
		if guard.active and guard != _lookout and guard.global_position.distance_squared_to(at) <= 130.0:
			guard.hear_sound(at, radius, kind)


func _on_caught(guard: LayeredStealthGuard) -> void:
	if not retry_pending and phase < Phase.SUPPER:
		last_captor = guard.name
		_fail("The watch caught Rook." if phase != Phase.ALLEY else "The thugs caught Rook.")


func _fail(copy: String) -> void:
	retry_pending = true
	capture_count += 1
	player.set_interaction_locked(true)
	for guard in _guards:
		guard.active = false
	_call(player, copy, 1.45)
	get_tree().create_timer(1.4, false).timeout.connect(_reload.bind(false))


func _reload(fresh: bool) -> void:
	get_viewport().set_input_as_handled()
	_retry = {} if fresh else {"count": capture_count, "captor": last_captor, "roof": respawn_on_roof, "controller": controller}
	var result := get_tree().reload_current_scene()
	if result != OK:
		_retry = {}
		push_error("Could not reload Midnight Manhunt: %s" % error_string(result))


func _create_hud() -> void:
	_eye.position = Vector2(31, 92)
	_eye.scale = Vector2(0.36, 0.36)
	_objective = _make_panel(28, 500.0, Color("171827"))
	_objective.get_parent().position = Vector2(28, 28)
	_prompt = _make_panel(25, 390.0, Color("171827"))


func _make_panel(font_size: int, width: float, tint: Color) -> Label:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = tint
	fill.border_color = Color("a18968")
	fill.set_border_width_all(2)
	fill.set_corner_radius_all(6)
	fill.content_margin_left = 15
	fill.content_margin_right = 15
	fill.content_margin_top = 8
	fill.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", fill)
	var label := Label.new()
	label.custom_minimum_size.x = width
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	$HUD.add_child(panel)
	return label


func _update_objective() -> void:
	const GOALS := ["Get back home", "Get past the market search", "Reach the fire escape",
		"Find the tide gate", "Get inside", "", ""]
	_objective.text = GOALS[phase]


func _update_hud() -> void:
	_eye.location_hidden = $Player/ExposureSensor.exposure_name() == "HIDDEN"
	var viewport := get_viewport().get_visible_rect().size
	_prompt.get_parent().position = Vector2(0.5 * (viewport.x - 420.0), viewport.y - 90.0)


func _call(speaker: Node3D, line: String, seconds: float, delay := 0.0) -> void:
	var label := _make_panel(25, 320.0 if line.length() < 80 else 450.0, Color("242033"))
	label.text = line
	var panel := label.get_parent() as PanelContainer
	panel.hide()
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(-9, -1), Vector2(10, -1), Vector2(-2, 14)])
	tail.color = Color("a18968")
	panel.add_child(tail)
	_bubbles.append({"speaker": speaker, "panel": panel, "tail": tail, "starts": _elapsed + delay,
		"ends": _elapsed + delay + seconds, "offset": 1.88})


func _update_bubbles() -> void:
	var viewport := get_viewport().get_visible_rect().size
	for index in range(_bubbles.size() - 1, -1, -1):
		var bubble := _bubbles[index]
		var panel := bubble["panel"] as PanelContainer
		if not is_instance_valid(bubble["speaker"]) or _elapsed >= bubble["ends"]:
			panel.queue_free()
			_bubbles.remove_at(index)
			continue
		if _elapsed < bubble["starts"]:
			continue
		var anchor: Vector3 = bubble["speaker"].global_position + Vector3.UP * bubble["offset"]
		var at := _camera.unproject_position(anchor)
		panel.visible = not _camera.is_position_behind(anchor) and Rect2(Vector2.ZERO, viewport).has_point(at)
		panel.position = Vector2(clampf(at.x - panel.size.x * 0.48, 12, viewport.x - panel.size.x - 12),
			maxf(at.y - panel.size.y - 19.0, 84.0))
		bubble["tail"].position = Vector2(clampf(at.x - panel.position.x, 11, panel.size.x - 11), panel.size.y - 1)
