extends SkeletonModifier3D

var head_yaw := 0.0
var chest_yaw := 0.0
var head_tilt := 0.0
var _head := -1
var _spine := -1


func _ready() -> void:
	_head = get_skeleton().find_bone("Head_2")
	_spine = get_skeleton().find_bone("Spine")


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if _spine >= 0:
		var chest := skeleton.get_bone_pose_rotation(_spine)
		skeleton.set_bone_pose_rotation(_spine, chest * Quaternion(Vector3.UP, chest_yaw))
	if _head >= 0:
		var head := skeleton.get_bone_pose_rotation(_head)
		skeleton.set_bone_pose_rotation(_head, head * Quaternion(Vector3.UP, head_yaw) * Quaternion(Vector3.FORWARD, head_tilt))
