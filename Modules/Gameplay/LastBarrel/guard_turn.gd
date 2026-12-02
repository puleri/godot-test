extends SkeletonModifier3D

# These offsets are additive to the authored idle and walking poses.
var head_offset := 0.0
var shoulder_offset := 0.0
var hip_offset := 0.0
var foot_offset := 0.0
var _head := -1
var _shoulders := -1
var _hips := -1
var _feet: Array[int] = []


func configure(head_name: String, shoulder_name: String, hip_name: String, foot_names: Array[String]) -> void:
	var rig := get_skeleton()
	_head = rig.find_bone(head_name)
	_shoulders = rig.find_bone(shoulder_name)
	_hips = rig.find_bone(hip_name)
	for foot_name in foot_names:
		var foot := rig.find_bone(foot_name)
		if foot >= 0:
			_feet.append(foot)


func _process_modification() -> void:
	var rig := get_skeleton()
	_rotate(rig, _hips, hip_offset)
	_rotate(rig, _shoulders, shoulder_offset)
	_rotate(rig, _head, head_offset)
	for foot in _feet:
		_rotate(rig, foot, foot_offset)


func _rotate(rig: Skeleton3D, bone: int, amount: float) -> void:
	if bone < 0 or absf(amount) < 0.00001:
		return
	var pose := rig.get_bone_global_pose(bone)
	var axis := (rig.global_basis.inverse() * Vector3.UP).normalized()
	pose.basis = Basis(axis, amount) * pose.basis
	rig.set_bone_global_pose(bone, pose)
