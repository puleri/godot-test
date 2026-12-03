extends Node3D
## A marked dispatch survives capture. A deliberate restart begins at landfall.

signal ready_for_play
signal dispatch_delivered

enum Phase { FIND_PRESS, SEND_DISPATCH, SENDING, COMPLETE }

const INTERACT_REACH := 1.35
const DELIVERY_SECONDS := 4.6
const CABLE_SAG := 0.37
const HARBOR_DEPTH := -1.5

static var _retry_state: Dictionary = {}

@onready var player = $Player
@onready var camera: Camera3D = $LevelCamera
@onready var _navigation: NavigationRegion3D = $Walkable
@onready var _guards: Array[Node] = $Guards.get_children()
@onready var _press: Marker3D = $Points/Press
@onready var _windlass: Marker3D = $Points/Windlass
@onready var _basket: Node3D = $Machinery/Basket
@onready var _cable_origin: Marker3D = $Machinery/CableOrigin
@onready var _cable_end: Marker3D = $Machinery/CableEnd
@onready var _arm: Node3D = $Machinery/PressArm
@onready var _die: MeshInstance3D = $Machinery/PressDie
@onready var _crank: Node3D = $Machinery/WindlassCrank
@onready var _objective: Label = $HUD/Objective/Contents/Text
@onready var _prompt: Label = $HUD/Prompt/Text
@onready var _caption: Label = $HUD/Caption/Text
@onready var _eye: AlertEye = $HUD/AlertEye
@onready var _contact: AudioStreamPlayer3D = $Machinery/PressAudio
@onready var _cable_sound: AudioStreamPlayer3D = $Machinery/CableAudio
@onready var _answer: AudioStreamPlayer3D = $Machinery/AnswerAudio
@onready var _seal_impression: MeshInstance3D = $Machinery/SealImpression
@onready var _answer_lamp: OmniLight3D = $Machinery/AnswerLamp
@onready var _answer_window: MeshInstance3D = $Machinery/AnswerWindow

var phase := Phase.FIND_PRESS
var pressed := false
var completed := false
var capture_count := 0
var retry_pending := false
var controller := false
var _delivery_elapsed := 0.0
var _caption_remaining := 0.0
var _crank_angle := 0.0


func _ready() -> void:
	# Text is authored for the same scale as The Last Barrel's story HUD.
	get_window().content_scale_size = Vector2i(1440, 900)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	_crank_angle = _crank.rotation.x
	for guard: StealthGuard in _guards:
		guard.player_caught.connect(_caught)
	player.noise_emitted.connect(_on_noise)
	if not _retry_state.is_empty():
		var previous := _retry_state
		_retry_state = {}
		pressed = previous["pressed"]
		capture_count = previous["capture_count"]
		controller = previous["controller"]
		if pressed:
			phase = Phase.SEND_DISPATCH
			player.global_position = $Points/Checkpoint.global_position
			player.reset_procedural_motion()
			player.snap_camera()
		_show_caption("The dispatch is safe." if pressed else "Back at the landing.", 2.7)
	else:
		_show_caption("I still have the seal. Kit only needs the impression.", 4.3)
	_seal_impression.visible = pressed
	_update_ui()
	NavigationServer3D.map_changed.connect(_on_navigation_map_changed)
	_navigation.bake_navigation_mesh(false)


func _on_navigation_map_changed(map: RID) -> void:
	if map != _navigation.get_navigation_map():
		return
	NavigationServer3D.map_changed.disconnect(_on_navigation_map_changed)
	for guard: StealthGuard in _guards:
		guard.navigation_ready = true
	ready_for_play.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.35):
		controller = true
	elif event is InputEventKey or event is InputEventMouseButton:
		controller = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("restart"):
		_restart()
	elif completed and event.is_action_pressed("dialogue_advance"):
		_restart()
	elif not retry_pending and event.is_action_pressed("interact") and _interact():
		get_viewport().set_input_as_handled()


func _restart() -> void:
	get_viewport().set_input_as_handled()
	_retry_state = {}
	var result := get_tree().reload_current_scene()
	if result != OK:
		push_error("Could not restart The Dead Letter Lift: %s" % error_string(result))


func _interact() -> bool:
	if phase == Phase.FIND_PRESS and _near(_press):
		_stamp()
		return true
	if phase in [Phase.FIND_PRESS, Phase.SEND_DISPATCH] and _near(_windlass):
		if pressed:
			_send()
		else:
			_show_caption("Blank paper won't tell Kit who sent it.", 2.9)
		return true
	return false


func _physics_process(delta: float) -> void:
	if not retry_pending and phase < Phase.SENDING and player.global_position.y < HARBOR_DEPTH:
		retry("Rook slipped into the harbor.")
	if phase == Phase.SENDING:
		_tick_delivery(delta)
	if _caption_remaining > 0.0:
		_caption_remaining = maxf(0.0, _caption_remaining - delta)
		_caption.get_parent().visible = _caption_remaining > 0.0
	_update_ui()


func _stamp() -> void:
	pressed = true
	phase = Phase.SEND_DISPATCH
	var at_rest := _die.position.y
	var action := create_tween().set_parallel()
	action.tween_property(_arm, "rotation:z", -0.48, 0.16)
	action.tween_property(_die, "position:y", at_rest - 0.18, 0.16)
	action.chain().tween_callback(_press_contact)
	action.chain().tween_property(_arm, "rotation:z", 0.0, 0.30)
	action.tween_property(_die, "position:y", at_rest, 0.30)
	_show_caption("Kit gets the impression. I keep the seal.", 3.1)


func _press_contact() -> void:
	_seal_impression.show()
	_contact.play()


func _send() -> void:
	phase = Phase.SENDING
	player.set_interaction_locked(true)
	for guard: StealthGuard in _guards:
		guard.active = false
	_caption_remaining = 0.0
	_caption.get_parent().hide()
	$Machinery/Basket/Dispatch.show()
	var center := _cable_origin.global_position.lerp(_cable_end.global_position, 0.45)
	player.frame_delivery(center + Vector3(0.25, -1.13, 0.1))
	_cable_sound.play()


func _tick_delivery(delta: float) -> void:
	_delivery_elapsed += delta
	var progress := smoothstep(0.01, 0.90, _delivery_elapsed / DELIVERY_SECONDS)
	_basket.global_position = _cable_origin.global_position.lerp(_cable_end.global_position, progress)
	_basket.global_position.y -= sin(progress * PI) * CABLE_SAG
	_basket.rotation.z = sin(_delivery_elapsed * 5.0) * 0.055 * sin(progress * PI)
	_crank.rotation.x = _crank_angle - progress * TAU * 2.0
	if _delivery_elapsed >= DELIVERY_SECONDS:
		_finish()


func _finish() -> void:
	phase = Phase.COMPLETE
	completed = true
	_answer_window.show()
	_answer_lamp.show()
	_answer_lamp.light_energy = 0.0
	create_tween().tween_property(_answer_lamp, "light_energy", 2.3, 0.45)
	_answer.play()
	_show_caption("One light from Kit. The lift still works.", 5.4)
	dispatch_delivered.emit()


func _caught() -> void:
	if phase < Phase.SENDING:
		retry("The watch caught Rook.")


func retry(reason: String) -> void:
	if retry_pending or phase >= Phase.SENDING:
		return
	retry_pending = true
	capture_count += 1
	player.set_interaction_locked(true)
	for guard: StealthGuard in _guards:
		guard.active = false
	_show_caption(reason, 1.2)
	get_tree().create_timer(1.1, false).timeout.connect(_reload_checkpoint)


func _reload_checkpoint() -> void:
	_retry_state = {"pressed": pressed, "capture_count": capture_count, "controller": controller}
	var result := get_tree().reload_current_scene()
	if result != OK:
		_retry_state = {}
		retry_pending = false
		player.set_interaction_locked(false)
		for guard: StealthGuard in _guards:
			guard.active = true
		push_error("Could not restore The Dead Letter Lift: %s" % error_string(result))


func _on_noise(at: Vector3, radius: float, kind: String) -> void:
	for guard: LayeredStealthGuard in _guards:
		guard.hear_sound(at, radius, kind)


func _near(target: Marker3D) -> bool:
	var offset: Vector3 = target.global_position - player.global_position
	return player.is_on_floor() and absf(offset.y) < 0.65 and Vector2(offset.x, offset.z).length() <= INTERACT_REACH


func _show_caption(line: String, seconds: float) -> void:
	_caption.text = line
	_caption_remaining = seconds
	_caption.get_parent().show()


func _update_ui() -> void:
	var key := "Circle" if controller else "E"
	var prompt := ""
	match phase:
		Phase.FIND_PRESS:
			_objective.text = "Press the Night Seal"
			if _near(_press):
				prompt = "%s   Stamp the dispatch" % key
			elif _near(_windlass):
				prompt = "%s   Check the basket" % key
		Phase.SEND_DISPATCH:
			_objective.text = "Send the dispatch to Kit"
			if _near(_windlass):
				prompt = "%s   Turn the windlass" % key
		Phase.SENDING:
			_objective.text = "Dispatch on the line"
		Phase.COMPLETE:
			_objective.text = "Dispatch received"
			prompt = ("Cross" if controller else "Space") + "   Replay chapter"
	_prompt.text = prompt
	_prompt.get_parent().visible = not prompt.is_empty() and not retry_pending
	_eye.visible = phase < Phase.SENDING
	_eye.location_hidden = $Player/ExposureSensor.exposure_name() == "HIDDEN"
