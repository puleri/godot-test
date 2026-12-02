extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(15.0).timeout.connect(func(): quit(1))
	change_scene_to_file("res://Levels/TheLastBarrelQuarters.tscn")
	await scene_changed
	var level = current_scene
	await level.ready_for_play
	level.set_physics_process(false)
	var actors: Array = [level.get_node("People/TeaWatch"), level.master]
	for actor in actors:
		actor.set_physics_process(false)
		var driver = actor._turn_driver
		assert(driver != null)
		var initial: float = driver.pivot.global_rotation.y
		driver.request(initial + 1.2)
		driver.advance(0.03)
		assert(absf(driver.pose.head_offset) > 0.01)
		assert(is_zero_approx(driver.pose.shoulder_offset))
		assert(is_zero_approx(driver.pose.hip_offset))
		assert(absf(angle_difference(initial, driver.pivot.global_rotation.y)) < 0.001)
		driver.advance(0.05)
		assert(absf(driver.pose.shoulder_offset) > 0.01)
		assert(is_zero_approx(driver.pose.hip_offset))
		driver.advance(0.08)
		assert(absf(driver.pose.hip_offset) > 0.01)
		assert(absf(angle_difference(initial, driver.pivot.global_rotation.y)) < 0.001)
		driver.advance(0.10)
		assert(absf(angle_difference(initial, driver.pivot.global_rotation.y)) > 0.01)
		for i in 90:
			driver.advance(1.0 / 60.0)
		assert(not driver.turning)
		assert(absf(angle_difference(driver.pivot.global_rotation.y, initial + 1.2)) < 0.02)
	print("PASS head, shoulders, hips and feet turn sequence")
	quit()
