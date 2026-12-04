extends SceneTree
## Start from the authored ship checkpoint, fixture the final strongbox state,
## then exercise the real interact and comic input handlers on both devices.

const DESTINATION := "res://Levels/MidnightManhunt.tscn"
var failures := 0


func _initialize() -> void:
	Input.use_accumulated_input = false
	_run.call_deferred()


func _run() -> void:
	create_timer(30.0).timeout.connect(func(): push_error("Chapter handoff timed out"); quit(1))
	for joypad in [false, true]:
		change_scene_to_file("res://Levels/TheLastBarrelShip.tscn")
		await scene_changed
		var level = current_scene
		await level.ready_for_play
		level._place_player(level._point("Seal"))
		level._set_ship_step(level.ShipStep.TAKE_SEAL)
		level.get_node("Ships/OutboundMerchant/PurserCabin/Strongbox/Lid").rotation.x = -1.7
		level.seal.show()
		await _tap(KEY_E, JOY_BUTTON_B, joypad)
		_check(level.seal.collected and level.comic.panel == 0, "Taking the seal starts the first panel")
		for panel in range(1, 4):
			await _tap(KEY_SPACE, JOY_BUTTON_A, joypad)
			_check(current_scene == level and level.comic.panel == panel, "Ending panel %d remains on screen" % panel)
		await _tap(KEY_SPACE, JOY_BUTTON_A, joypad)
		_check(current_scene != null and current_scene.scene_file_path == DESTINATION, "Fresh advance loads Level 1-2")
	unload_current_scene()
	await process_frame
	print("CHAPTER HANDOFF: %d failed" % failures)
	quit(1 if failures else 0)


func _tap(key: Key, button: JoyButton, joypad: bool) -> void:
	for pressed in [true, false]:
		var event: InputEvent
		if joypad:
			var pad := InputEventJoypadButton.new()
			pad.button_index = button
			pad.pressed = pressed
			event = pad
		else:
			var keyboard := InputEventKey.new()
			keyboard.physical_keycode = key
			keyboard.keycode = key
			keyboard.pressed = pressed
			event = keyboard
		Input.parse_input_event(event)
		await process_frame
	await process_frame


func _check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ", description)
	else:
		failures += 1
		push_error(description)
