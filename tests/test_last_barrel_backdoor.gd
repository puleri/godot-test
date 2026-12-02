extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var l = load("res://Levels/TheLastBarrel.tscn").instantiate()
 root.add_child(l)
 current_scene = l
 await process_frame
 await physics_frame
 l.phase = l.Phase.LEAVE_OFFICE
 var p = l.player
 var door = l.get_node("Quay/Office/SleepingRoom/BackDoor")
 p.global_position = Vector3(-24.9, 0.49, -5.3)
 l._interact()
 assert(not l.back_chair_moved and door.rotation.y == 0)
 p.global_position = Vector3(-24.9, 0.49, -3.4)
 l._interact()
 assert(l.back_chair_moved)
 l._interact()
 assert(absf(door.rotation.y) > 1.0)
 await physics_frame
 var query = PhysicsRayQueryParameters3D.create(Vector3(-24.9, 0.5, -3.9), Vector3(-24.9, 0.5, -5.1), 1)
 query.exclude = [p.get_rid()]
 var hit = l.get_world_3d().direct_space_state.intersect_ray(query)
 assert(hit.is_empty(), "Doorway obstructed: %s" % hit)
 p.global_position = Vector3(-24.9, 0.49, -5.2)
 await physics_frame
 assert(l.phase == l.Phase.SORTING)
 print("PASS back door chair, clearance, and escape objective")
 quit()
