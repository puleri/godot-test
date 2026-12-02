extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(15.0).timeout.connect(func(): quit(1))
	var level = load("res://Levels/TheLastBarrel.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	await level.ready_for_play
	level.player.set_physics_process(false)
	level.phase = level.Phase.ENTER_OFFICE
	var dispatch = level._quarters_dispatch

	# The chest can be found before either clue. Trying the default settings
	# keeps it shut, and backing out returns movement to the player.
	level.player.global_position = Vector3(-23.0, 0.49, -2.5)
	assert(level._interact())
	assert(level.modal == level.Modal.DISPATCH and level.player.dispatch_closeup)
	for frame in 20:
		level.player._frame_quay()
	var chest_at: Vector3 = dispatch.chest_position()
	var camera: Camera3D = level.player.overview_camera
	assert(camera.global_position.distance_to(chest_at) < 2.6)
	assert(camera.is_position_in_frustum(chest_at + Vector3(0, 0.16, 0.43)))
	_press(level, "interact")
	assert(not dispatch.opened and level.modal == level.Modal.DISPATCH)
	_press(level, "secondary_action")
	assert(level.modal == level.Modal.NONE and not level.player.dispatch_closeup)

	level.player.global_position = Vector3(-17.8, 0.49, -2.95)
	assert(level._dispatch_target() == dispatch.Target.LEDGER and level._interact())
	level.player.global_position = Vector3(-26.45, 0.49, -3.15)
	assert(level._dispatch_target() == dispatch.Target.CHART and level._interact())
	assert(not level.back_chair_moved)
	level._update_ui()
	assert(level._prompt.text.ends_with("Read the berth chart"))

	level.player.global_position = Vector3(-23.0, 0.49, -2.5)
	assert(level._interact())
	_press_pad(level, JOY_BUTTON_DPAD_RIGHT)
	_press_pad(level, JOY_BUTTON_DPAD_RIGHT)
	assert(dispatch._selector_text[0].text == "CRANE BERTH")
	_press(level, "move_down")
	_press(level, "move_left")
	assert(dispatch._selector_text[1].text == "☾ ••")
	_press(level, "interact")
	assert(dispatch.opened and level.modal == level.Modal.NONE and level.player.dispatch_closeup)
	assert(dispatch._receipt.visible and dispatch._receipt_ink.text.contains("OMIT FROM MANIFEST"))
	assert(level._interact() and level.modal == level.Modal.NONE)
	assert(level.phase == level.Phase.ENTER_OFFICE)
	assert(dispatch._receipt.layers == level.get_node("Quay/Office/SleepingRoom/Chest").layers)
	await create_timer(maxf(0.5, dispatch._latch_sound.stream.get_length() + 0.15)).timeout
	assert(is_equal_approx(dispatch._drawer.position.z, 0.81))
	unload_current_scene()
	await process_frame
	print("PASS quarters clues, latch, and signed receipt")
	quit()


func _press(level: Node, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	level._unhandled_input(event)


func _press_pad(level: Node, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	level._unhandled_input(event)
