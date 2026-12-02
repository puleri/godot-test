extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var level = load("res://Levels/TheLastBarrel.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	await process_frame
	var warehouses = level.get_node("Quay/ShoreWarehouses")
	var meshes = warehouses.find_children("*", "MeshInstance3D", true, false)
	assert(meshes.size() >= 5)
	for mesh in meshes:
		var bounds: AABB = mesh.get_aabb()
		var east = (mesh.global_transform * (bounds.position + Vector3(bounds.size.x, 0, 0))).x
		assert(east < -32.0, "%s extends onto the quay at x=%.2f" % [mesh.get_path(), east])
	assert(level.has_node("Quay/Office/WestExterior"))
	assert(level.has_node("Quay/SailRepairYard"))
	print("PASS warehouse backdrop clears the expanded quay")
	quit()
