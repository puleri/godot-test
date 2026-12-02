extends RefCounted

const TurnPose := preload("res://Modules/Gameplay/LastBarrel/guard_turn.gd")
const SHOULDER_DELAY := 0.06
const HIP_DELAY := 0.15
const FOOT_DELAY := 0.25

var pivot: Node3D
var pose: TurnPose
var target_yaw := 0.0
var elapsed := 0.0
var turning := false
var _last_request := 0.0


func _init(turning_pivot: Node3D, rig: Skeleton3D, is_crow: bool) -> void:
	pivot = turning_pivot
	target_yaw = pivot.global_rotation.y
	_last_request = target_yaw
	pose = TurnPose.new()
	pose.name = "ProceduralTurn"
	rig.add_child(pose)
	if is_crow:
		pose.configure("Head_2", "Spine", "Pelvis", ["Foot.L", "Foot.R"])
	else:
		pose.configure("Head", "Bone.004", "Base", [])


func request(yaw: float) -> void:
	if absf(angle_difference(_last_request, yaw)) > 0.25 or (not turning and absf(angle_difference(pivot.global_rotation.y, yaw)) > 0.035):
		elapsed = 0.0
		turning = true
	_last_request = yaw
	target_yaw = yaw


func advance(delta: float) -> void:
	if not turning:
		return
	elapsed += delta
	var error := angle_difference(pivot.global_rotation.y, target_yaw)
	var head := clampf(error * 0.8, -0.65, 0.65)
	var shoulders := clampf(error * 0.42, -0.38, 0.38) if elapsed >= SHOULDER_DELAY else 0.0
	var hips := clampf(error * 0.18, -0.16, 0.16) if elapsed >= HIP_DELAY else 0.0
	if elapsed >= FOOT_DELAY:
		pivot.global_rotation.y = rotate_toward(pivot.global_rotation.y, target_yaw, 4.5 * delta)
		error = angle_difference(pivot.global_rotation.y, target_yaw)
		head = clampf(error * 0.8, -0.65, 0.65)
		shoulders = clampf(error * 0.42, -0.38, 0.38)
		hips = clampf(error * 0.18, -0.16, 0.16)
	var blend := 1.0 - exp(-18.0 * delta)
	pose.hip_offset = lerpf(pose.hip_offset, hips, blend)
	pose.shoulder_offset = lerpf(pose.shoulder_offset, shoulders - hips, blend)
	pose.head_offset = lerpf(pose.head_offset, head - shoulders, blend)
	pose.foot_offset = lerpf(pose.foot_offset, -hips * 0.7, blend)
	if absf(error) < 0.01 and absf(pose.head_offset) < 0.015 and absf(pose.shoulder_offset) < 0.015 and absf(pose.hip_offset) < 0.015:
		turning = false
		pose.head_offset = 0.0
		pose.shoulder_offset = 0.0
		pose.hip_offset = 0.0
		pose.foot_offset = 0.0


func gaze_offset() -> float:
	return pose.hip_offset + pose.shoulder_offset + pose.head_offset
