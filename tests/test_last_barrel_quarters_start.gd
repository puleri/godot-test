extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(20.0).timeout.connect(func(): quit(1))
	change_scene_to_file("res://Levels/TheLastBarrelQuarters.tscn")
	await scene_changed
	var level = current_scene
	await level.ready_for_play
	assert(level.phase == level.Phase.ENTER_OFFICE)
	assert(level.checkpoint == level.Checkpoint.OFFICE)
	assert(level.door_unlocked and level.pins.seated == level.Pins.CONTACTS.size())
	assert(level._quarters_intro > 0.0 and level.player.interaction_locked)
	await create_timer(1.6).timeout
	assert(level._behind_coats() and level.player.interaction_locked)
	await create_timer(2.0).timeout
	assert(level._quarters_intro == 0.0 and not level.player.interaction_locked)
	assert(level._behind_coats() and not level._seen())
	for label in [level._objective, level._prompt]:
		assert(label.get_theme_font("font") is FontFile)
		assert(not label.text.contains("/"))
	assert(level._prompt.get_node("InkBacking").material.shader != null)
	assert(not level._prompt.text.contains("Hidden behind the coats"))
	# The ordinary restart of this scene returns to the same playable intro.
	level._retry.clear()
	reload_current_scene()
	await scene_changed
	level = current_scene
	await level.ready_for_play
	assert(level._quarters_intro > 0.0 and level.door_unlocked)
	print("PASS quarters playtest scene and restart")
	quit()
