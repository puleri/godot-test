extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(15.0).timeout.connect(func(): quit(1))
	change_scene_to_file("res://Levels/TheLastBarrelQuarters.tscn")
	await scene_changed
	var level = current_scene
	await level.ready_for_play
	await create_timer(2.0).timeout
	assert(level._behind_coats() and level.player._location_hidden)
	assert(level._alert_eye.location_hidden)
	assert(level._alert_eye._closed_target and level._alert_eye._closed_amount > 0.98)
	var visual: GeometryInstance3D = level.player.visual_pivot.find_children("*", "GeometryInstance3D", true, false)[0]
	var original_overlay: Material = visual.material_overlay
	assert(is_zero_approx(visual.transparency))
	assert(is_equal_approx(level._alert_eye.texture_progress_bar.tint_under.a, 0.38))
	await create_timer(1.6).timeout
	level.player.set_physics_process(false)
	level._place_player(Vector3(-8.0, 0.49, 1.0))
	await physics_frame
	await create_timer(0.4).timeout
	assert(not level.player._location_hidden and not level._alert_eye._closed_target)
	assert(visual.material_overlay == original_overlay and is_zero_approx(visual.transparency))
	print("PASS hidden eye and unchanged player materials")
	quit()
