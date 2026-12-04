extends "res://Levels/DeadLetterLift/watch.gd"

@export var inspection_point := -1
@export var barrel_lid: Node3D


func can_see_player() -> bool:
	return name != &"Lookout" and super.can_see_player()


func raise_alarm() -> void:
	awareness = 1.0
	last_seen_position = _player.global_position
	_lost_sight_elapsed = 0.0
	_change_state(GuardState.CHASE)


func _arrive() -> void:
	if _target_index == inspection_point:
		_inspect_stall()
	super._arrive()


func _inspect_stall() -> void:
	if _visual_pivot == null:
		return
	var inspection := create_tween().set_parallel()
	inspection.tween_property(_visual_pivot, "rotation:z", -0.28, 0.26)
	if barrel_lid != null:
		inspection.tween_property(barrel_lid, "rotation:x", -1.16, 0.26)
	inspection.chain().tween_interval(0.55)
	inspection.chain().set_parallel(true)
	inspection.tween_property(_visual_pivot, "rotation:z", 0.0, 0.29)
	if barrel_lid != null:
		inspection.tween_property(barrel_lid, "rotation:x", 0.0, 0.29)
