extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(40.0).timeout.connect(func():
		push_error("The quarters watch check timed out")
		quit(1))
	change_scene_to_file("res://Levels/TheLastBarrel.tscn")
	await scene_changed
	var level = current_scene
	await level.ready_for_play
	level.player.set_physics_process(false)
	level.guard.active = false
	level.sentinel.active = false
	level._smoking = false
	level._rest_pipe()
	level.phase = level.Phase.ENTER_OFFICE
	level.checkpoint = level.Checkpoint.OFFICE
	level._checkpoint_pins = level.Pins.CONTACTS.size()
	level.door_unlocked = true
	level.door.rotation.y = deg_to_rad(101.0)
	level._place_player(Vector3(-6.1, 0.49, 4.30))
	await create_timer(1.6).timeout
	assert(level._quarters_intro > 0.0 and level.player.interaction_locked, "Rook is still in the entry scene")
	assert(level._behind_coats(), "Rook has moved into the coat rack's cover")
	assert(level.camera.is_position_in_frustum(level.player.position + Vector3.UP * 0.4))
	assert(level.camera.is_position_in_frustum(level._tea_watch.actor.position + Vector3.UP))
	var guard_eye: Vector3 = level._tea_watch.actor.position + Vector3.UP * 0.95
	var player_head: Vector3 = level.player.position + Vector3.UP * 0.32
	assert(not level._ray_clear(guard_eye, player_head), "The coat rack physically blocks the watch's sightline")
	await create_timer(1.8).timeout
	assert(level._quarters_intro == 0.0 and not level.player.interaction_locked and not level._seen())
	assert(not level._prompt.text.contains("Hidden behind the coats"))
	assert(level.player._quarters_camera_weight == 0.0)

	var rounds := {}
	for frame in 1120:
		await physics_frame
		assert(not level._seen() and not level._restart_queued)
		rounds[level._tea_watch.activity()] = true
	assert(rounds.has("WATCHING THE DOOR") and rounds.has("CHECKING THE KITCHEN"), "The tea watch cycles between its posts")
	level._place_player(Vector3(-6.1, 0.49, 5.25))
	await physics_frame
	level._place_player(Vector3(-6.1, 0.49, 4.30))
	await create_timer(0.12).timeout
	assert(level._quarters_intro == 0.0 and not level.player.interaction_locked, "Reentering never replays the cutscene")
	level._place_player(Vector3(-6.80, 0.49, 3.69))
	assert(level._interact() and level._tea_watch.distracted(), "The kettle creates a new window")
	await create_timer(4.1).timeout
	assert(not level._tea_watch.distracted(), "The tea watch resumes after the rattle")

	level.phase = level.Phase.STUDY
	var landing: Node3D = level._landing_watch.actor
	level._place_player(landing.global_position + Vector3(0, 0.49, -0.60))
	await create_timer(0.22).timeout
	assert(level._landing_watch.sees_player and level._alert_eye.extra_awareness > 0.0,
		"The landing watch warns the player before confirming a sighting")
	level._place_player(Vector3(-8.42, 3.29, -0.12))
	await create_timer(0.6).timeout
	assert(not level._seen() and level._landing_watch.awareness == 0.0, "Breaking sight in cover clears suspicion")

	level._office_patrolling = true
	level._master_pause = 10.0
	level.master.position = Vector3(-8.30, 2.8, -2.70)
	level.master.rotation.y = 0.0
	level._place_player(Vector3(-8.30, 3.29, -1.10))
	level._on_noise(level.player.position, 5.0, "FOOTSTEPS")
	assert(level._master_listening == 0.0, "The runner muffles footsteps")
	level._place_player(Vector3(-9.60, 3.29, -1.10))
	level._on_noise(level.player.position, 5.0, "FOOTSTEPS")
	assert(level._master_listening > 0.0 and level._master_awareness > 0.0, "The shipmaster investigates footsteps on bare boards")
	level._place_player(Vector3(-8.30, 3.29, -2.06))
	for frame in 240:
		if not is_instance_valid(level):
			break
		await physics_frame
	assert(not is_instance_valid(level), "The shipmaster confirms and captures a player left in the open")
	level = current_scene
	await level.ready_for_play
	assert(level.phase == level.Phase.ENTER_OFFICE and level.door_unlocked,
		"A confirmed sighting retries at the quarters with the lock picked")
	await process_frame
	unload_current_scene()
	await process_frame
	print("PASS quarters entry, cover, patrol windows, distraction, awareness, and retry")
	quit()
