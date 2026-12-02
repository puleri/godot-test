extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var level = load("res://Levels/TheLastBarrel.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	await process_frame
	var player = level.player
	var dining = level.get_node("Quay/Office/DiningRoom")
	var sleeping = level.get_node("Quay/Office/SleepingRoom")
	for room in [dining, sleeping]:
		var floorboard = room.get_node("Floorboard")
		assert(floorboard.global_position.y > 0.04)
		assert(floorboard.mesh is BoxMesh)
	player.global_position = Vector3(-17, 0.49, 1.0)
	player._frame_quay()
	assert(player.overview_camera.cull_mask & dining.get_node("Floorboard").layers)
	assert(not player.overview_camera.cull_mask & sleeping.get_node("Floorboard").layers)
	var door = level.get_node("Quay/Office/DiningRoom/BedroomDoor")
	door.rotation.y = -PI / 2
	player._frame_quay()
	assert(player.overview_camera.cull_mask & sleeping.get_node("Floorboard").layers)
	player.global_position = Vector3(-26, 0.49, 1.0)
	door.rotation.y = 0
	player._frame_quay()
	assert(player.overview_camera.cull_mask & sleeping.get_node("Floorboard").layers)
	assert(not player.overview_camera.cull_mask & dining.get_node("Floorboard").layers)
	print("PASS room floors and door visibility")
	quit()
