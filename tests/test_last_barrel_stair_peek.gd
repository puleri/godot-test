extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(15.0).timeout.connect(func(): quit(1))
	change_scene_to_file("res://Levels/TheLastBarrel.tscn")
	await scene_changed
	var level = current_scene
	await level.ready_for_play
	level.set_physics_process(false)
	var player = level.player
	player.set_physics_process(false)
	player.set_process(false)
	var upper_mesh: GeometryInstance3D = player._upper_geometry[0]
	var master_mesh: GeometryInstance3D = player._master_geometry[0]
	var camera: Camera3D = player.overview_camera

	player.global_position = Vector3(-6.03, 0.49, 1.5)
	player._frame_quay()
	assert((camera.cull_mask & player.OFFICE_UPPER) == 0)

	level.master.global_position = Vector3(-7.75, 2.8, -3.18)
	player.global_position = Vector3(-6.03, 2.55, -2.0)
	player._frame_quay()
	player._update_office_actors()
	player._update_upper_fade(0.08)
	var first_step := upper_mesh.transparency
	assert(first_step > 0.32 and first_step < 1.0)
	assert(is_equal_approx(first_step, master_mesh.transparency))
	assert((camera.cull_mask & player.OFFICE_UPPER) != 0)
	assert((camera.cull_mask & player.OFFICE_GROUND) != 0)
	player._update_upper_fade(0.4)
	assert(is_equal_approx(upper_mesh.transparency, 0.32))

	# The peek does not build awareness. A close approach upstairs does.
	level._office_patrolling = true
	level._master_awareness = 0.4
	level._tick_master_sight(0.15)
	assert(not level._master_visible and level._master_awareness < 0.4)
	player.global_position = Vector3(-7.5, 3.29, -3.18)
	player._frame_quay()
	player._update_upper_fade(0.4)
	assert(is_zero_approx(upper_mesh.transparency))
	assert(is_zero_approx(master_mesh.transparency))
	await physics_frame
	level._tick_master_sight(0.15)
	assert(level._master_visible)

	# Descending returns to the peek, then fades the room away.
	player.global_position = Vector3(-6.03, 2.55, -2.0)
	player._frame_quay()
	player._update_upper_fade(0.4)
	assert(is_equal_approx(upper_mesh.transparency, 0.32))
	player.global_position = Vector3(-6.03, 0.49, 1.5)
	player._frame_quay()
	player._update_upper_fade(0.08)
	assert(upper_mesh.transparency > 0.32 and upper_mesh.transparency < 1.0)
	assert((camera.cull_mask & player.OFFICE_UPPER) != 0)
	player._update_upper_fade(0.4)
	assert(is_equal_approx(upper_mesh.transparency, 1.0))
	assert((camera.cull_mask & player.OFFICE_UPPER) == 0)
	print("PASS upstairs fade, stair peek, and detection on the landing")
	quit()
