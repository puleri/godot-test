extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var level = load("res://Levels/TheLastBarrel.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	await process_frame
	var player = level.player
	player.quay_intro = 0.0
	# Move through both kitchen corners, the back of the wing, and around its
	# far corner. Check consecutive frames rather than teleporting the camera.
	var paths = [
		[Vector3(-6.8, 0.49, -8.6), Vector3(-14, 0.49, -8.6)],
		[Vector3(-14, 0.49, -5.1), Vector3(-31.3, 0.49, -5.1)],
		[Vector3(-31.3, 0.49, -5.1), Vector3(-31.3, 0.49, 3.4)],
		[Vector3(-31.3, 0.49, 3.4), Vector3(-31.3, 0.49, -5.1)],
	]
	for path in paths:
		player.global_position = path[0]
		player._focus = path[0]
		for i in 120:
			player._frame_quay()
		var last_eye: Vector3 = player.overview_camera.global_position
		var last_basis: Basis = player.overview_camera.global_basis
		for i in 180:
			player.global_position = path[0].lerp(path[1], float(i + 1) / 180.0)
			player._frame_quay()
			var eye: Vector3 = player.overview_camera.global_position
			var basis: Basis = player.overview_camera.global_basis
			assert(eye.distance_to(last_eye) < 0.45, "Camera jumped at %s" % player.global_position)
			assert(last_basis.x.dot(basis.x) > 0.99, "Camera rolled abruptly at %s" % player.global_position)
			assert(basis.x.x > 0.7, "Camera controls flipped at %s" % player.global_position)
			last_eye = eye
			last_basis = basis
	# An exterior wall between lens and player is temporarily cleared.
	player.global_position = Vector3(-31.3, 0.49, -3.0)
	player._set_office_view(0)
	player.overview_camera.global_position = Vector3(-28.0, 2.0, -3.0)
	player._update_exterior_occlusion(0.016)
	var wall = level.get_node("Quay/Office/WestExterior/WestGable")
	assert(wall.transparency == 1.0, "Far-corner wall should not hide Rook")
	player.overview_camera.global_position = Vector3(-31.3, 8.0, -3.0)
	for i in 60:
		player._update_exterior_occlusion(1.0 / 60.0)
	assert(wall.transparency < 0.01, "Wall should reappear after the view clears")
	print("PASS smooth alley tracking, stable heading and corner visibility")
	quit()
