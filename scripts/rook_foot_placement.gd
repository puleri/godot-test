extends RefCounted
## World-space ankle contacts over the authored gait. All distances scale with the rig.

var enabled := true
var stride_extension := 1.0
var touchdown_yaw := 0.0
var compact_pivot_stance := false
var turn_step_speed := 0.0
var stride_length := 1.0
var phase := 0.0
var grounded := false
var speed := 0.0
var weight_shift := Vector3.ZERO
var toe_probe_distance := 0.0
var hold_contacts := false
var planted: Array[bool] = [false, false]
var anchors: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var feet: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _idle: Array[Transform3D] = []
var _front: Array[Transform3D] = []
var _contact_phase: Array[float] = [0.25, 0.75]
var _swing_from: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _was_stance: Array[bool] = [false, false]
var _early_swing: Array[bool] = [false, false]
var _last_cycle: Array[float] = [0.0, 0.0]
var _contact_valid: Array[bool] = [false, false]
var _swing_start_cycle: Array[float] = [0.52, 0.52]
var _settling := -1
var _settle_time := 0.0
var _settle_duration := 0.16
var _regaining_support := false
var _initialized := false
var _was_moving := false
var _was_holding := false
var _body: CharacterBody3D
var _leg_length := 1.0
var _clearance: Array[float] = [0.03, 0.03]
var _support: Array[Node3D] = [null, null]
var _last_support: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]


func configure(skeleton: Skeleton3D, legs: Array[Vector3i], player: CharacterBody3D, idle: Animation, walk: Animation, model_forward := Vector3.RIGHT) -> void:
	_body = player
	_idle.clear()
	_front.clear()
	var original: Array[Transform3D] = []
	for bone in skeleton.get_bone_count():
		original.append(skeleton.get_bone_pose(bone))
	_sample(skeleton, idle, 0.0)
	for chain in legs:
		_idle.append(skeleton.get_bone_global_pose(chain.z))
		_front.append(skeleton.get_bone_global_pose(chain.z))
	_leg_length = (skeleton.global_basis * (skeleton.get_bone_global_pose(legs[0].x).origin - skeleton.get_bone_global_pose(legs[0].y).origin)).length()
	_leg_length += (skeleton.global_basis * (skeleton.get_bone_global_pose(legs[0].y).origin - skeleton.get_bone_global_pose(legs[0].z).origin)).length()
	# Preserve the ankle's authored clearance above the collision capsule's sole.
	var bottom := 0.0
	for shape in player.find_children("*", "CollisionShape3D", true, false):
		if shape.shape is CapsuleShape3D:
			bottom = shape.global_position.y - shape.shape.height * shape.global_basis.y.length() * 0.5 - player.global_position.y
	for i in 2:
		_clearance[i] = clampf((skeleton.global_transform * _idle[i].origin).y - player.global_position.y - bottom, _leg_length * 0.025, _leg_length * 0.12)
	var model := skeleton.get_parent() as Node3D
	var forward := (skeleton.global_basis.inverse() * (model.global_basis * model_forward)).normalized()
	var minimum := [INF, INF]
	var maximum := [-INF, -INF]
	for frame in 96:
		var sample_phase := float(frame) / 96.0
		_sample(skeleton, walk, walk.length * sample_phase)
		for i in 2:
			var pose := skeleton.get_bone_global_pose(legs[i].z)
			var along := pose.origin.dot(forward)
			minimum[i] = minf(minimum[i], along)
			if along > maximum[i]:
				maximum[i] = along
				_contact_phase[i] = sample_phase
				_front[i] = pose
	for i in 2:
		_front[i].basis = _idle[i].basis
	stride_length = minf(_leg_length * 2.0, maxf(((maximum[0] - minimum[0]) + (maximum[1] - minimum[1])) * (skeleton.global_basis * forward).length(), _leg_length))
	for bone in original.size():
		skeleton.set_bone_pose(bone, original[bone])
	reset()


func pivot_gait_speed(speed_mps: float, yaw_rate: float, radius: float) -> float:
	turn_step_speed = absf(yaw_rate) * radius
	var gait_speed := Vector2(speed_mps, turn_step_speed).length()
	stride_extension = speed_mps / gait_speed if gait_speed > 0.001 else 0.0
	var stance_time := 0.52 * stride_length / maxf(gait_speed, 0.01)
	touchdown_yaw = clampf(yaw_rate * stance_time * 0.5, -0.38, 0.38)
	return gait_speed


func reset() -> void:
	_initialized = false
	_was_moving = false
	_was_holding = false
	_settling = -1
	_settle_time = 0.0
	_regaining_support = false
	grounded = false
	weight_shift = Vector3.ZERO
	for i in 2:
		planted[i] = false
		_was_stance[i] = false
		_early_swing[i] = false
		_contact_valid[i] = false
		_support[i] = null


func solve_targets(skeleton: Skeleton3D, authored: Array[Transform3D], delta: float) -> Array[Transform3D]:
	if not enabled or not grounded or _idle.size() != 2:
		reset()
		return authored
	var moving := speed + turn_step_speed > _leg_length * 0.035
	if not _initialized:
		for i in 2:
			feet[i] = skeleton.global_transform * authored[i]
			anchors[i] = _on_ground(feet[i], i, true)
			feet[i] = anchors[i]
			planted[i] = _contact_valid[i]
			_swing_from[i] = feet[i]
		_initialized = true
	for i in 2:
		_follow_support(i)
	if hold_contacts:
		# Keep both feet at their contacts while the body loads or absorbs impact.
		_settling = -1
		for i in 2:
			if not _was_holding and not planted[i]:
				anchors[i] = _on_ground(feet[i], i, true)
			feet[i] = anchors[i]
			planted[i] = _contact_valid[i]
			_was_stance[i] = false
			_early_swing[i] = false
	elif moving:
		_settling = -1
		var forward := Vector3.ZERO
		var side := Vector3.ZERO
		var turn_weight := 0.0
		if compact_pivot_stance and turn_step_speed > 0.0:
			var model := skeleton.get_parent() as Node3D
			forward = model.global_basis.x.normalized()
			side = forward.cross(Vector3.UP)
			turn_weight = clampf(turn_step_speed / _leg_length, 0.0, 1.0)
		for i in 2:
			var cycle := fposmod(phase - _contact_phase[i], 1.0)
			if cycle < _last_cycle[i]:
				_early_swing[i] = false
			_last_cycle[i] = cycle
			# An abrupt start/reversal may reach the stance limit before the usual
			# toe-off. Start a continuous swing here; never drag a locked ankle.
			var separation := feet[i].origin - _body.global_position
			separation.y = 0.0
			if _was_stance[i] and separation.length() > _leg_length * 0.66:
				_early_swing[i] = true
			var outward := Vector3.ZERO
			var inside_edge := 0.0
			if turn_weight > 0.0:
				var idle_separation := skeleton.global_basis * (_idle[i].origin - _idle[1 - i].origin)
				outward = side * signf(idle_separation.dot(side))
				# Lift a contact if the turning body is about to sweep it across center.
				inside_edge = _leg_length * 0.015 * turn_weight
				if separation.dot(outward) < inside_edge:
					_early_swing[i] = true
			var stance := cycle < 0.52 and not _early_swing[i]
			if stance:
				if not _was_stance[i] or not _contact_valid[i]:
					anchors[i] = _on_ground(feet[i], i, true)
				feet[i] = anchors[i] if _contact_valid[i] else skeleton.global_transform * authored[i]
			else:
				if _was_stance[i] or not _was_moving:
					_swing_from[i] = feet[i]
					_swing_start_cycle[i] = cycle
				var progress := clampf((cycle - _swing_start_cycle[i]) / maxf(1.0 - _swing_start_cycle[i], 0.01), 0.0, 1.0)
				var landing := _front[i]
				landing.origin = _idle[i].origin.lerp(landing.origin, stride_extension)
				var target := skeleton.global_transform * landing
				if turn_weight > 0.0:
					# Shorten pivot steps to keep the feet under the hips.
					var offset := target.origin - _body.global_position
					target.origin -= forward * offset.dot(forward) * turn_weight
				if absf(touchdown_yaw) > 0.0001:
					var lead := Basis(Vector3.UP, touchdown_yaw)
					target.origin = _body.global_position + lead * (target.origin - _body.global_position)
					target.basis = lead * target.basis
				target = _on_ground(target, i)
				var previous := feet[i].origin
				feet[i] = _swing_from[i].interpolate_with(target, smoothstep(0.0, 1.0, progress))
				feet[i].origin.y += sin(progress * PI) * _leg_length * 0.15
				if turn_weight > 0.0:
					var swing_side := (feet[i].origin - _body.global_position).dot(outward)
					feet[i].origin += outward * maxf(inside_edge - swing_side, 0.0)
				if compact_pivot_stance:
					var swing_speed := maxf(_leg_length * 4.0, Vector2(speed, turn_step_speed).length() * 2.36)
					feet[i].origin = previous.move_toward(feet[i].origin, swing_speed * delta)
				if toe_probe_distance > 0.0:
					feet[i] = _on_ground(feet[i], i, false, true)
			planted[i] = stance and _contact_valid[i]
			_was_stance[i] = stance
	else:
		_recover_stance(skeleton, delta)
	_was_moving = moving and not hold_contacts
	_was_holding = hold_contacts
	var support_center := Vector3.ZERO
	var count := 0.0
	for i in 2:
		if planted[i]:
			support_center += feet[i].origin
			count += 1.0
	var shift := Vector3.ZERO
	if count > 0.0 and moving:
		shift = support_center / count - _body.global_position
		shift.y = 0.0
		shift = shift.limit_length(_leg_length * 0.045)
	weight_shift = weight_shift.lerp(shift, 1.0 - exp(-16.0 * delta))
	var result: Array[Transform3D] = []
	for foot in feet:
		result.append(skeleton.global_transform.affine_inverse() * foot)
	return result


func _recover_stance(skeleton: Skeleton3D, delta: float) -> void:
	var desired: Array[Transform3D] = []
	for i in 2:
		desired.append(_on_ground(skeleton.global_transform * _idle[i], i))
	if _was_moving and not planted[0] and not planted[1]:
		# A stop can fall between contacts. Land the foot with the shorter
		# recovery step first so support comes back without a lunge.
		_begin_recovery(_first_recovery_foot(desired), true)
	elif _settling < 0:
		var worst := 0.045
		var next := -1
		for i in 2:
			var error := feet[i].origin.distance_to(desired[i].origin) / _leg_length
			error += feet[i].basis.orthonormalized().get_rotation_quaternion().angle_to(desired[i].basis.orthonormalized().get_rotation_quaternion()) * 0.16
			if not planted[i] and _contact_valid[i]:
				# Finish the unplanted foot before moving an existing support.
				error += 1.0
			if error > worst:
				worst = error
				next = i
		if next >= 0:
			_begin_recovery(next)

	for i in 2:
		_was_stance[i] = false
		_early_swing[i] = false
		if i == _settling:
			planted[i] = false
		elif planted[i]:
			feet[i] = anchors[i]
	if _settling < 0:
		return

	var index := _settling
	var destination := desired[index]
	_settle_time += delta
	var duration := _settle_duration * 0.75 if _regaining_support else _settle_duration
	var progress := clampf(_settle_time / duration, 0.0, 1.0)
	feet[index] = _swing_from[index].interpolate_with(destination, smoothstep(0.0, 1.0, progress))
	if not _regaining_support:
		feet[index].origin.y += sin(progress * PI) * _leg_length * 0.085
	if toe_probe_distance > 0.0:
		feet[index] = _on_ground(feet[index], index, false, true)
	if progress >= 1.0:
		anchors[index] = _on_ground(feet[index], index, true)
		feet[index] = anchors[index]
		planted[index] = _contact_valid[index]
		_settling = -1


func _begin_recovery(index: int, regain_support := false) -> void:
	_settling = index
	_swing_from[index] = feet[index]
	_settle_time = 0.0
	_regaining_support = regain_support


func _first_recovery_foot(desired: Array[Transform3D]) -> int:
	var nearest := INF
	var index := 0
	for i in 2:
		if _floor_below(desired[i].origin).is_empty():
			continue
		var distance := feet[i].origin.distance_squared_to(desired[i].origin)
		if distance < nearest:
			nearest = distance
			index = i
	return index


func _on_ground(pose: Transform3D, index: int, bind_contact := false, lift_only := false) -> Transform3D:
	# No contact across a ledge: leave the proposed animation target in place.
	var hit := _floor_below(pose.origin)
	if toe_probe_distance > 0.0:
		# This rig's foot bone points along its long toe. Clear the next tread
		# when the toe reaches the riser before the ankle.
		var toe := _floor_below(pose.origin + pose.basis.y.normalized() * toe_probe_distance)
		if not toe.is_empty() and not hit.is_empty() and toe.position.y > hit.position.y:
			hit = toe
	if not hit.is_empty():
		var floor_height: float = hit.position.y + _clearance[index]
		pose.origin.y = maxf(pose.origin.y, floor_height) if lift_only else floor_height
		if bind_contact:
			_contact_valid[index] = true
			_support[index] = hit.collider as Node3D
			if _support[index] != null:
				_last_support[index] = _support[index].global_transform
	elif bind_contact:
		_contact_valid[index] = false
		_support[index] = null
	return pose


func _floor_below(position: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(position + Vector3.UP * _leg_length * 0.6, position - Vector3.UP * _leg_length * 0.65, _body.collision_mask, [_body.get_rid()])
	var hit := _body.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.normal.y >= cos(_body.floor_max_angle):
		return hit
	return {}


func _follow_support(index: int) -> void:
	if is_instance_valid(_support[index]):
		var transform := _support[index].global_transform
		var change := transform * _last_support[index].affine_inverse()
		anchors[index] = change * anchors[index]
		feet[index] = change * feet[index]
		_swing_from[index] = change * _swing_from[index]
		_last_support[index] = transform


func _sample(skeleton: Skeleton3D, animation: Animation, time: float) -> void:
	# Imported clips can omit immutable tracks. Never carry idle offsets into walk.
	skeleton.reset_bone_poses()
	for track in animation.get_track_count():
		var path := animation.track_get_path(track)
		if path.get_subname_count() != 1:
			continue
		var bone := skeleton.find_bone(path.get_subname(0))
		if bone < 0:
			continue
		match animation.track_get_type(track):
			Animation.TYPE_POSITION_3D:
				skeleton.set_bone_pose_position(bone, animation.position_track_interpolate(track, time))
			Animation.TYPE_ROTATION_3D:
				skeleton.set_bone_pose_rotation(bone, animation.rotation_track_interpolate(track, time))
			Animation.TYPE_SCALE_3D:
				skeleton.set_bone_pose_scale(bone, animation.scale_track_interpolate(track, time))
