extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(20.0).timeout.connect(func(): quit(1))
	change_scene_to_file("res://Levels/TheLastBarrel.tscn")
	await scene_changed
	var level = current_scene
	await level.ready_for_play
	var player = level.player
	player.set_physics_process(false)
	level.set_physics_process(false)
	await physics_frame

	# Both sides of the old wall have a continuous floor, with no wall at the seam.
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	for x in [-16.0, -14.0, -12.8, -12.3]:
		var floor_query := PhysicsRayQueryParameters3D.create(Vector3(x, 4.3, 0), Vector3(x, 2.4, 0), 1)
		var floor_hit: Dictionary = space.intersect_ray(floor_query)
		assert(not floor_hit.is_empty() and absf(floor_hit.position.y - 2.8) < 0.05)
	var seam_query := PhysicsRayQueryParameters3D.create(Vector3(-13.4, 3.35, -1.5), Vector3(-11.9, 3.35, -1.5), 1)
	assert(space.intersect_ray(seam_query).is_empty())
	var extension_floor: MeshInstance3D = level.get_node("Quay/Office/UpperFloor/BedroomExtension/Bedroom floor")
	var original_floor: MeshInstance3D = level.get_node("Quay/Office/UpperFloor/WritingRoomFloor")
	var ext_edge: float = extension_floor.global_position.x + (extension_floor.mesh as BoxMesh).size.x * 0.5
	var original_edge: float = original_floor.global_position.x - (original_floor.mesh as BoxMesh).size.x * 0.5
	assert(absf(ext_edge - original_edge) < 0.001)
	var new_rear: MeshInstance3D = level.get_node("Quay/Office/UpperFloor/BedroomExtension/North wall")
	var old_rear: MeshInstance3D = level.get_node("Quay/Office/UpperFloor/UpperRearWall")
	var new_rear_edge: float = new_rear.global_position.x + (new_rear.mesh as BoxMesh).size.x * 0.5
	var old_rear_edge: float = old_rear.global_position.x - (old_rear.mesh as BoxMesh).size.x * 0.5
	assert(absf(new_rear_edge - old_rear_edge) < 0.001)
	for x in [-12.69, -12.64, -12.59]:
		var seam_wall := PhysicsRayQueryParameters3D.create(Vector3(x, 3.5, -3.5), Vector3(x, 3.5, -4.8), 1)
		assert(not space.intersect_ray(seam_wall).is_empty())
	for boundary in [
		[Vector3(-14.0, 3.5, 3.5), Vector3(-14.0, 3.5, 4.8)],
		[Vector3(-9.0, 3.5, 3.5), Vector3(-9.0, 3.5, 4.8)],
		[Vector3(-14.0, 3.5, -3.5), Vector3(-14.0, 3.5, -4.8)],
		[Vector3(-9.0, 3.5, -3.5), Vector3(-9.0, 3.5, -4.8)],
		[Vector3(-16.0, 3.5, 0.0), Vector3(-17.5, 3.5, 0.0)],
		[Vector3(-4.6, 3.5, 2.0), Vector3(-3.1, 3.5, 2.0)],
	]:
		var wall_query := PhysicsRayQueryParameters3D.create(boundary[0], boundary[1], 1)
		assert(not space.intersect_ray(wall_query).is_empty())
	player.global_position = Vector3(-15.0, 3.29, -1.5)
	player._frame_quay()
	assert(level._in_office() and player._office_mask == player.OFFICE_UPPER)
	assert(not level.get_node("People/LandingWatch").visible)

	# A nearby sound brings the shipmaster out of focused work.
	level.phase = level.Phase.STUDY
	level._quarters_entered = true
	level._office_patrolling = true
	level.master.global_position = Vector3(-9.0, 2.8, -2.1)
	player.global_position = Vector3(-9.0, 3.29, -0.6)
	level._on_noise(player.global_position, 3.4, "LANDING")
	assert(level._master_listening > 0.0)
	level._tick_office_patrol(0.25)
	assert(level._master_focus > 0.0 and level._master_cone.visible)
	assert(absf(level._master_pose.head_yaw) > 0.0)
	level._master_listening = 0.01
	level._tick_office_patrol(0.1)
	for i in 30:
		level._tick_office_patrol(0.1)
	assert(is_zero_approx(level._master_focus))
	print("PASS expanded bedroom floor, room view, and shipmaster response")
	quit()
