extends SceneTree
## Drive the playable route through the scene's real input and physics.
## godot --headless --fixed-fps 60 --script res://tests/test_tidewatch.gd

var level: Node3D
var player: CharacterBody3D
var failed := false


func _initialize() -> void:
	call_deferred("run")


func tick(frames: int) -> void:
	for i in frames:
		await physics_frame


func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS ", message)
	else:
		print("FAIL ", message, " at ", player.position)
		failed = true


func set_key(code: Key, pressed: bool) -> void:
	var button := InputEventKey.new()
	button.physical_keycode = code
	button.pressed = pressed
	Input.parse_input_event(button)


func key(code: Key) -> void:
	set_key(code, true)
	await tick(2)
	set_key(code, false)
	await tick(2)


func go(to: float, frames := 210) -> void:
	Input.action_press("move_right")
	for i in frames:
		if player.position.x >= to or level.caught:
			break
		await tick(1)
	Input.action_release("move_right")
	await tick(6)
	check(player.position.x >= to and not level.caught, "walk to x %.2f" % to)


func jump_to(to: float) -> void:
	Input.action_press("move_right")
	await tick(2)
	Input.action_press("jump")
	await tick(2)
	Input.action_release("jump")
	for i in 65:
		if player.position.x >= to or level.caught:
			break
		await tick(1)
	Input.action_release("move_right")
	await tick(12)
	check(player.position.x >= to and player.is_on_floor() and not level.caught, "jump to x %.2f" % to)


func lean_open(index: int) -> void:
	var door: Node3D = level.dock.doors[index]
	var inside := door.global_position.x + 1.5
	var next_door: Node3D = level.dock.doors[index + 1] if index == 0 else level.dock.escape_gate
	var guard: LayeredStealthGuard = level.get_node("Guards").get_child(index)
	check(not level.fog.can_see_x(inside), "closed shutter %d masks its bay" % index)
	check(not guard.visible and guard.active, "haze hides the Hound while its patrol remains active")
	Input.action_press("move_right")
	for i in 30:
		if player.leaning:
			break
		await tick(1)
	var contact_x := player.position.x
	await tick(5)
	var density: float = level.fog._transition_density.y
	check(density > 0.0 and density < 1.0, "peek starts an eased haze transition")
	await tick(40)
	check(player.leaning and not door.opened and door.get_node("Panel").collision_layer == 1, "walking into shutter %d starts a peek" % index)
	check(absf(player.position.x - contact_x) < 0.1, "Rook plants his feet during the peek")
	check(level.fog.can_see_x(inside), "peeking reveals the next bay")
	check(guard.visible and is_equal_approx(level.fog.hound_visibility_at(guard.position.x), 1.0), "the Hound appears as the haze clears")
	check(not level.fog.can_see_x(next_door.global_position.x + 1.0), "peeking keeps the farther door occluded")
	Input.action_release("move_right")
	await tick(5)
	density = level.fog._transition_density.y
	check(not guard.visible and density > 0.0 and density < 1.0, "release hides the Hound while the haze returns")
	await tick(33)
	check(not player.leaning and not door.opened, "releasing movement ends the peek")
	check(not level.fog.can_see_x(inside), "ending the peek masks the bay again")
	await key(KEY_E)
	check(level.fog.can_see_x(inside), "open shutter leaves the bay visible")
	Input.action_press("move_right")
	for i in 60:
		if player.position.x > door.position.x + 0.2:
			break
		await tick(1)
	Input.action_release("move_right")
	await tick(2)
	check(door.opened and player.position.x > door.position.x, "Interact opens shutter %d before crossing" % index)


func click_lamp(index: int) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = level.camera.unproject_position(level.dock.lamps[index].position)
	click.pressed = true
	root.push_input(click, true)
	await tick(2)
	click = click.duplicate()
	click.pressed = false
	root.push_input(click, true)


func run() -> void:
	var scene_path := "res://Levels/Tidewatch.tscn"
	var editable := "--editable" in OS.get_cmdline_user_args()
	if editable:
		scene_path = "res://Levels/TidewatchEditable.tscn"
	var error := change_scene_to_file(scene_path)
	if error != OK:
		push_error("Could not open Tidewatch: %s" % error_string(error))
		quit(1)
		return
	await scene_changed
	level = current_scene
	player = level.player
	await tick(25)
	var guards := level.get_node("Guards").get_children()
	check(player.is_on_floor(), "Rook is grounded")
	check(is_equal_approx(player.max_walk_speed, 4.2) and is_equal_approx(guards[0].run_speed, 4.6) and is_equal_approx(guards[0].walk_speed, 0.8), "shared movement values")
	check(NavigationServer3D.map_get_path(guards[0]._agent.get_navigation_map(), Vector3(11, 0, 0), Vector3(6.35, 0, 0), true).size() > 1, "guard has connected navigation")
	await key(KEY_E)
	check(not level.lever_pulled, "cannot use winch remotely")
	await go(0.64)
	await click_lamp(0)
	await tick(22)
	check(level.dock.lamps[0].collision_layer == 8, "shutter occludes actual mouse shot")
	await lean_open(0)
	await key(KEY_F)
	await tick(22)
	check(level.dock.lamps[0].collision_layer == 0, "slingshot breaks warehouse lamp")
	await go(2.4)
	await jump_to(3.55)
	check(player.position.y > 1.1, "Rook lands on the step")
	await go(3.91)
	await jump_to(5.65)
	check(player.position.y > 2.20, "Rook lands on the catwalk")
	await key(KEY_F)
	await tick(25)
	check(level.dock.lamps[1].collision_layer == 0, "second warehouse lamp breaks")
	await go(16.85)
	await lean_open(1)
	var pump = guards[1]
	await click_lamp(2)
	await tick(22)
	check(level.dock.lamps[2].collision_layer == 0, "mouse aim breaks pump lamp")
	check(pump.guard_state == StealthGuard.GuardState.SEARCH, "Hound searches after breaking glass")
	for i in 320:
		if pump.position.z < -1.42:
			break
		await tick(1)
	check(pump.position.z < -1.42, "investigation clears side-scrolling lane")
	Input.action_press("quiet_walk")
	await go(22.42)
	Input.action_release("quiet_walk")
	await go(23.69)
	await jump_to(25.6)
	await go(26.64)
	await key(KEY_F)
	await tick(20)
	check(not level.fog.can_see_x(35.6), "closed floodgate masks the east quay")
	await key(KEY_E)
	check(level.lever_pulled and level.dock.escape_gate.opened, "winch raises floodgate")
	check(level.fog.can_see_x(35.6), "raising the floodgate reveals the east quay")
	await go(35.6)
	check(level.escaped, "arrival at east quay clears scene")
	await key(KEY_R)
	check(current_scene != level and not current_scene.escaped and not current_scene.dock.doors[0].opened, "restart resets encounter")
	level = current_scene
	player = level.player
	set_key(KEY_D, true)
	set_key(KEY_CTRL, true)
	await tick(18)
	check(is_equal_approx(player.velocity.x, 6.3), "Ctrl and D sprint at the shared speed")
	set_key(KEY_SHIFT, true)
	await tick(18)
	check(is_equal_approx(player.velocity.x, 1.89), "Shift quiet walk takes priority over Ctrl sprint")
	set_key(KEY_SHIFT, false)
	set_key(KEY_CTRL, false)
	await tick(18)
	check(is_equal_approx(player.velocity.x, 4.2), "releasing Ctrl returns to walking speed")
	set_key(KEY_D, false)
	player.position = Vector3(6.25, 2.3, 0.0)
	await tick(15)
	check(level.sensor.exposure >= level.sensor.exposed_threshold, "lit catwalk exposes Rook")
	await click_lamp(0)
	await tick(24)
	check(level.sensor.exposure <= level.sensor.hidden_threshold, "breaking the lamp immediately restores shadow")
	player.position = level.get_node("Guards/PumpWatch").position + Vector3(0.25, 0.49, 0)
	await tick(130)
	check(level.caught and player.interaction_locked, "close contact triggers capture and locks movement")
	# Fixed FPS can run the whole encounter faster than the audio thread drains.
	await create_timer(0.2, true, false, true).timeout
	unload_current_scene()
	await tick(10)
	await check_stealth_features(scene_path)
	if editable:
		await check_authored_edits(scene_path)
	quit(int(failed))


func check_authored_edits(scene_path: String) -> void:
	var scene := (load(scene_path) as PackedScene).instantiate()
	var dock := scene.get_node("Drydock")
	var step := dock.get_node("Service Step") as Node3D
	step.position.y = 1.25
	var lamp := dock.get_node("Warehouse West Lamp").duplicate() as StaticBody3D
	lamp.position = Vector3(-2.5, 1.1, 0)
	dock.add_child(lamp)
	var shutter := dock.get_node("Warehouse Shutter").duplicate() as Node3D
	shutter.position.x = -1.7
	dock.add_child(shutter)
	root.add_child(scene)
	current_scene = scene
	level = scene
	player = level.player
	# The route test already covers sound-triggered guard reactions. Leave the
	# audio streams unloaded for this accelerated layout check.
	level._door_sound.stream = null
	level._glass_sound.stream = null
	await tick(25)
	var ground_ray := PhysicsRayQueryParameters3D.create(Vector3(3.45, 1.4, 0), Vector3(3.45, 0.8, 0), 1)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ground_ray)
	check(is_equal_approx(hit.get("position", Vector3.ZERO).y, 1.25), "moving a step also moves its collision")
	check(is_equal_approx(level.fog.visibility_span.y, shutter.global_position.x), "fog uses the nearest authored shutter's actual transform")
	await key(KEY_F)
	await tick(24)
	check(lamp.collision_layer == 0, "duplicating a lamp keeps it shootable")
	Input.action_press("move_right")
	await tick(85)
	await key(KEY_E)
	await tick(20)
	Input.action_release("move_right")
	check(shutter.opened and player.position.x > shutter.position.x, "duplicating a shutter keeps it playable")
	unload_current_scene()
	await tick(10)


func check_stealth_features(scene_path: String) -> void:
	change_scene_to_file(scene_path)
	await scene_changed
	level = current_scene
	player = level.player
	await tick(25)
	var sprint_rings := []
	level.child_entered_tree.connect(func(child: Node) -> void:
		if child.name == "SoundRing":
			sprint_rings.append(level._sprint_steps)
	)
	set_key(KEY_D, true)
	set_key(KEY_CTRL, true)
	await tick(50)
	set_key(KEY_D, false)
	set_key(KEY_CTRL, false)
	await tick(5)
	check(sprint_rings == [4], "a fading sound ring appears only on the fourth sprint step")
	var guards := level.get_node("Guards").get_children()
	var warehouse: LayeredStealthGuard = guards[0]
	var pump: LayeredStealthGuard = guards[1]
	player.position = Vector3(2.4, 0.49, 0)
	level.dock.doors[0].open()
	await tick(3)
	await key(KEY_Q)
	await tick(52)
	check(player.position.distance_to(level.grapple_anchor.global_position) < 0.2 and player.is_on_floor(), "grapple reaches the catwalk deck")
	check(not player.interaction_locked, "grapple releases movement at the perch")

	level.dock.doors[1].open()
	player.position = level.drain_entry.global_position
	await tick(5)
	await key(KEY_E)
	check(player.concealed and player.drain_exit == level.drain_exit, "drain peek conceals Rook at the entry")
	await key(KEY_Q)
	check(not player.concealed and player.position.distance_to(level.drain_entry.global_position) < 0.15, "cancel restores movement at the drain entry")
	await tick(3)
	await key(KEY_E)
	await key(KEY_E)
	check(not player.concealed and player.position.distance_to(level.drain_exit.global_position) < 0.2, "confirmed drain exit crosses the pump house")
	check(level.hud.score == 0, "drain traversal does not award a hiding pass")

	# Start from a known patrol layout, then let the Hound walk under its own controller.
	player.position = level.alcove.global_position - Vector3.RIGHT * 0.25
	pump.position = Vector3(23.6, 0, 0)
	pump._change_state(StealthGuard.GuardState.PATROL)
	await tick(5)
	await key(KEY_E)
	check(player.concealed and player.interaction_locked, "Interact takes cover at the alcove")
	for i in 610:
		if level.hud.score > 0:
			break
		await tick(1)
	check(level.hud.score == 100 and not level.caught, "a Hound passing while Rook hides awards Undetected +100")
	await tick(610)
	check(level.hud.score == 100, "repeat passes by that Hound do not farm score")
	await key(KEY_E)
	check(not player.concealed and not player.interaction_locked, "Interact leaves the alcove")

	# Put both patrols within earshot and fire from the open shutter.
	pump.position = Vector3(23.6, 0, 0)
	pump._change_state(StealthGuard.GuardState.PATROL)
	warehouse.position = Vector3(11.2, 0, 0)
	warehouse._change_state(StealthGuard.GuardState.PATROL)
	player.position = Vector3(17.82, 0.49, 0)
	await tick(5)
	await key(KEY_F)
	await tick(25)
	check(pump.investigation_reason == "BELL", "the slingshot rings the bell and redirects the pump Hound")
	check(warehouse.watch_remaining > 0 and warehouse.guard_state != StealthGuard.GuardState.SEARCH, "the second audible Hound holds its lane")
	var sentry_x := warehouse.position.x
	await tick(45)
	check(absf(warehouse.position.x - sentry_x) < 0.15, "sentry stops patrolling while holding the lane")
	await key(KEY_R)
	check(current_scene != level and current_scene.hud.score == 0, "restart resets run score")
	unload_current_scene()
	await tick(10)
