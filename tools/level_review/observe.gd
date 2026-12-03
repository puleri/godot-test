extends SceneTree
## Run an authored scene with repeatable inputs and capture the resulting viewport.

const CONTROLLER := preload("res://scripts/controller_input.gd")
const RECORD_BUDGET_BYTES := 24 * 1024 * 1024
const RECORD_MAX_FRAMES := 900
const RECORD_FPS := 15

var _spec: Dictionary
var _output: String
var _rendered: bool
var _events: Array[Dictionary] = []
var _checks: Array[Dictionary] = []
var _trace: Array[Dictionary] = []
var _capture_names: Dictionary = {}
var _physics_tick := 0
var _failed := false
var _recording := false
var _record_truncated := false
var _record_frames := 0
var _record_bytes := 0
var _next_record_tick := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 and (args.size() != 3 or args[2] != "--record"):
		printerr("Usage: godot --path . --script tools/level_review/observe.gd -- route.json output-directory [--record]")
		quit(2)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not parsed is Dictionary or not parsed.get("scene") is String or not parsed.get("steps") is Array:
		printerr("Expected a route JSON object with scene and steps.")
		quit(2)
		return
	_spec = parsed
	_output = ProjectSettings.globalize_path(args[1])
	if DirAccess.make_dir_recursive_absolute(_output) != OK:
		printerr("Could not create ", _output)
		quit(2)
		return
	_rendered = DisplayServer.get_name() != "headless"
	_recording = args.size() == 3
	if _recording and (not _rendered or DirAccess.make_dir_absolute(_output.path_join("frames")) != OK):
		printerr("Recording needs a rendered run and a fresh output directory.")
		quit(2)
		return
	Input.use_accumulated_input = false
	if change_scene_to_file(_spec.scene) != OK:
		printerr("Could not load ", _spec.scene)
		quit(2)
		return
	await scene_changed
	physics_frame.connect(_track)
	if _recording:
		process_frame.connect(_record_frame)
	for i in _spec.steps.size():
		var step: Dictionary = _spec.steps[i]
		var result := {"step": i + 1, "name": step.get("name", ""), "start_tick": _physics_tick}
		var ok := await _execute(step, result)
		result["end_tick"] = _physics_tick
		result["observed"] = _state()
		_events.append(result)
		if not ok:
			_failed = true
			printerr("Route failed at step ", i + 1, ": ", step, " / ", result)
			if _rendered:
				await _capture("route-failure")
			break
		print("REVIEW ", i + 1, " ", step.get("name", step.keys()[0]), " ", result["observed"])
	if _recording:
		if not _failed and not _record_truncated:
			await _wait(int(Engine.physics_ticks_per_second * 1.5))
		process_frame.disconnect(_record_frame)
		if _record_truncated:
			printerr("Recording stopped at the bounded frame or disk budget.")
			_failed = true
	_save_report(args[0])
	physics_frame.disconnect(_track)
	unload_current_scene()
	await process_frame
	quit(1 if _failed else 0)


func _execute(step: Dictionary, result: Dictionary) -> bool:
	if step.has("keys") and not await _hold(step.keys, int(step.get("frames", 1))):
		return false
	if step.has("buttons"):
		await _hold_buttons(step.buttons, int(step.get("frames", 1)))
	if step.has("move"):
		result["destination"] = step.move
		if not await _move(step):
			return false
	if step.has("wait"):
		await _wait(int(step.wait))
	if step.has("until"):
		for i in range(int(step.get("timeout", 600))):
			if _matches(step.until):
				break
			await physics_frame
		if not _matches(step.until):
			result["unmet_condition"] = step.until
			return false
	for path in step.get("expect", {}):
		var observed: Variant = _read_property(path)
		var matched: bool = _equals(observed, step.expect[path])
		_checks.append({"property": path, "expected": step.expect[path], "actual": _json_value(observed), "pass": matched})
		if not matched:
			return false
	if step.has("capture"):
		if _rendered:
			if not await _capture(step.capture):
				return false
		else:
			result["capture"] = "skipped in headless run"
	if step.has("overview") and _rendered:
		if not await _overview(step.overview):
			return false
	if step.has("profile") and _rendered:
		result["performance"] = await _profile(int(step.profile))
	return true


func _wait(ticks: int) -> void:
	for i in range(ticks):
		await physics_frame


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _hold(names: Array, ticks: int) -> bool:
	var codes: Array[Key] = []
	for key_name in names:
		var code := OS.find_keycode_from_string(str(key_name))
		if code == KEY_NONE:
			printerr("Unknown key ", key_name)
			return false
		codes.append(code)
	for code in codes:
		_key(code, true)
	await _wait(maxi(1, ticks))
	for code in codes:
		_key(code, false)
	await _wait(2)
	return true


func _hold_buttons(buttons: Array, ticks: int) -> void:
	for pressed in [true, false]:
		for button in buttons:
			var event := InputEventJoypadButton.new()
			event.button_index = int(button) as JoyButton
			event.pressed = pressed
			Input.parse_input_event(event)
		await _wait(maxi(1, ticks) if pressed else 2)


func _player() -> CharacterBody3D:
	if not is_instance_valid(current_scene):
		return null
	return current_scene.get_node_or_null(NodePath(_spec.get("player", "Player"))) as CharacterBody3D


func _stick(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _move(step: Dictionary) -> bool:
	var player := _player()
	if player == null:
		return false
	var destination: Vector3
	if step.move is String:
		var marker := current_scene.get_node_or_null(NodePath(step.move)) as Node3D
		if marker == null:
			printerr("No movement marker at ", step.move)
			return false
		destination = marker.global_position
	else:
		destination = _vector(step.move)
	var modifier := KEY_NONE
	if step.get("quiet", false):
		modifier = KEY_SHIFT
	elif step.get("sprint", false):
		modifier = KEY_CTRL
	if modifier != KEY_NONE:
		_key(modifier, true)
	var reached := false
	for i in range(int(step.get("timeout", 600))):
		if step.has("stop_when") and _matches(step.stop_when):
			reached = true
			break
		var camera := root.get_camera_3d()
		if not is_instance_valid(player) or camera == null:
			break
		var error := destination - player.global_position
		if step.has("height_tolerance") and absf(error.y) > float(step.height_tolerance):
			if Vector2(error.x, error.z).length() <= float(step.get("radius", 0.18)):
				printerr("Reached X/Z at the wrong height: ", player.global_position, " toward ", destination)
				break
		error.y = 0.0
		var tolerance := float(step.get("radius", 0.18))
		if error.length() <= tolerance:
			reached = true
			break
		var basis := camera.global_basis
		var right := CONTROLLER.camera_relative_direction(Vector2.RIGHT, basis)
		var back := CONTROLLER.camera_relative_direction(Vector2.DOWN, basis)
		var intensity := float(step.get("strength", 1.0))
		var input := Vector2(error.dot(right), error.dot(back)).normalized() * intensity
		_stick(JOY_AXIS_LEFT_X, input.x)
		_stick(JOY_AXIS_LEFT_Y, input.y)
		await physics_frame
	_stick(JOY_AXIS_LEFT_X, 0.0)
	_stick(JOY_AXIS_LEFT_Y, 0.0)
	if modifier != KEY_NONE:
		_key(modifier, false)
	await _wait(int(step.get("settle", 1)))
	return reached


func _read_property(path: String) -> Variant:
	if not is_instance_valid(current_scene):
		return null
	var parts := path.split(":", true, 1)
	var node := current_scene
	var property := path
	if parts.size() == 2:
		node = node.get_node_or_null(NodePath(parts[0])) if not parts[0].is_empty() else node
		property = parts[1]
	if node == null:
		return null
	var value: Variant = node
	for part in property.split("."):
		if value is Object and not is_instance_valid(value):
			return null
		if value is Object or value is Dictionary:
			value = value.get(part)
		elif value is Vector3 and part in ["x", "y", "z"]:
			value = value[part]
		else:
			return null
	return value


func _equals(actual: Variant, expected: Variant) -> bool:
	if (actual is int or actual is float) and (expected is int or expected is float):
		return is_equal_approx(float(actual), float(expected))
	return _json_value(actual) == expected


func _matches(conditions: Dictionary) -> bool:
	for property in conditions:
		if not _equals(_read_property(property), conditions[property]):
			return false
	return true


func _state() -> Dictionary:
	var data := {"scene": current_scene.scene_file_path if is_instance_valid(current_scene) else ""}
	var player := _player()
	if player != null:
		data["player"] = _array(player.global_position)
		data["floor"] = player.is_on_floor()
		data["velocity"] = _array(player.velocity)
		data["real_velocity"] = _array(player.get_real_velocity())
	var camera := root.get_camera_3d()
	if camera != null:
		data["camera"] = {"name": str(camera.name), "position": _array(camera.global_position), "rotation_degrees": _array(camera.global_rotation_degrees), "fov": camera.fov, "size": camera.size, "projection": camera.projection}
	for path in _spec.get("watch", []):
		data[path] = _json_value(_read_property(path))
	return data


func _track() -> void:
	_physics_tick += 1
	if _physics_tick % 15 == 0:
		_trace.append({"tick": _physics_tick, "state": _state()})


func _record_frame() -> void:
	if _record_truncated or _physics_tick < _next_record_tick:
		return
	_next_record_tick += roundi(float(Engine.physics_ticks_per_second) / RECORD_FPS)
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		return
	if image.get_width() > 800:
		image.resize(800, maxi(1, roundi(image.get_height() * 800.0 / image.get_width())), Image.INTERPOLATE_LANCZOS)
	var jpeg := image.save_jpg_to_buffer(0.82)
	if _record_frames >= RECORD_MAX_FRAMES or _record_bytes + jpeg.size() > RECORD_BUDGET_BYTES:
		_record_truncated = true
		return
	var file := FileAccess.open(_output.path_join("frames/%06d.jpg" % _record_frames), FileAccess.WRITE)
	if file == null:
		_record_truncated = true
		return
	file.store_buffer(jpeg)
	_record_frames += 1
	_record_bytes += jpeg.size()


func _capture(label: String) -> bool:
	if not label.is_valid_filename() or _capture_names.has(label):
		printerr("Invalid or repeated capture label: ", label)
		return false
	_capture_names[label] = true
	var was_paused := paused
	paused = true
	await process_frame
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	paused = was_paused
	if image == null or image.is_empty():
		printerr("The renderer returned no pixels for ", label)
		return false
	var destination := _output.path_join(label + ".png")
	if image.save_png(destination) != OK:
		printerr("Could not save ", destination)
		return false
	print("CAPTURE ", destination, " ", image.get_size())
	return true


func _overview(spec: Dictionary) -> bool:
	var current := root.get_camera_3d()
	var overview := Camera3D.new()
	overview.name = "ReviewOverview"
	overview.projection = Camera3D.PROJECTION_ORTHOGONAL
	overview.size = float(spec.size)
	overview.far = float(spec.get("far", 500.0))
	overview.cull_mask = int(spec.get("layers", 1048575))
	root.add_child(overview)
	overview.position = _vector(spec.eye)
	overview.look_at(_vector(spec.look), Vector3.FORWARD if bool(spec.get("top_down", false)) else Vector3.UP)
	var hidden: Array[Node] = []
	for path in spec.get("hide", []):
		var node := current_scene.get_node_or_null(NodePath(path))
		if node == null:
			node = _read_property(path) as Node
		if is_instance_valid(node) and node.has_method("hide") and bool(node.get("visible")):
			node.hide()
			hidden.append(node)
	var was_paused := paused
	paused = true
	overview.make_current()
	var saved := await _capture(spec.get("name", "overview"))
	overview.free()
	if is_instance_valid(current):
		current.make_current()
	for node in hidden:
		node.show()
	paused = was_paused
	return saved


func _profile(frames: int) -> Dictionary:
	var intervals := PackedFloat64Array()
	var cpu := PackedFloat64Array()
	var gpu := PackedFloat64Array()
	var draw_calls := 0.0
	var primitives := 0.0
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	await process_frame
	var prior := Time.get_ticks_usec()
	for i in range(maxi(frames, 1)):
		await process_frame
		var now := Time.get_ticks_usec()
		intervals.append((now - prior) / 1000.0)
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		draw_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		prior = now
	RenderingServer.viewport_set_measure_render_time(viewport, false)
	return {
		"frames": intervals.size(),
		"frame_ms": _percentiles(intervals),
		"render_cpu_ms": _percentiles(cpu),
		"render_gpu_ms": _percentiles(gpu),
		"draw_calls_mean": draw_calls / intervals.size(),
		"primitives_mean": primitives / intervals.size(),
		"viewport_pixels": str(root.get_texture().get_size()),
		"refresh_mode": DisplayServer.window_get_vsync_mode(),
	}


func _percentiles(samples: PackedFloat64Array) -> Dictionary:
	samples.sort()
	return {
		"p50": samples[floori(0.5 * (samples.size() - 1))],
		"p95": samples[floori(0.95 * (samples.size() - 1))],
	}


func _save_report(route: String) -> void:
	var data := {
		"route": route,
		"godot": Engine.get_version_info().string,
		"platform": OS.get_name(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"launch_arguments": OS.get_cmdline_args(),
		"physics_ticks_per_second": Engine.physics_ticks_per_second,
		"rendered": _rendered,
		"passed": not _failed,
		"steps": _events,
		"assertions": _checks,
		"trajectory": _trace,
	}
	if _recording:
		data["recording"] = {"fps": RECORD_FPS, "frames": _record_frames, "bytes": _record_bytes, "truncated": _record_truncated}
	var file := FileAccess.open(_output.path_join("run.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "  ", false, false) + "\n")
	else:
		printerr("Could not write the report in ", _output)
		_failed = true


func _array(vector: Vector3) -> Array:
	return [snappedf(vector.x, 0.001), snappedf(vector.y, 0.001), snappedf(vector.z, 0.001)]


func _vector(array: Array) -> Vector3:
	return Vector3(float(array[0]), float(array[1]), float(array[2]))


func _json_value(value: Variant) -> Variant:
	if value is Vector3:
		return _array(value)
	if value is StringName or value is NodePath:
		return str(value)
	if value is Object:
		return str(value)
	return value
