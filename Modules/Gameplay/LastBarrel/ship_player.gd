extends "res://scripts/exchange_player.gd"
## Shift from the dock overview to a closer view through the cutaway hull.

const LANTERN := preload("res://Modules/Gameplay/LastBarrel/search_lantern.tscn")
const OFFICE := preload("res://Modules/Gameplay/LastBarrel/office_layout.gd")
const Cutaway := preload("res://Modules/Gameplay/LastBarrel/dock_cutaway.gd")
const OFFICE_SHARED := 1 << 15
const OFFICE_GROUND := 1 << 16
const OFFICE_UPPER := 1 << 17
const DINING := 1 << 19
const BEDROOM := 1 << 20
const PLAYER_LAYER := 1 << 21
const OFFICE_SPEECH := 1 << (Cutaway.OFFICE_SPEECH_LAYER - 1)

signal office_view_changed(inside: bool)

var aboard := false
var quay_intro := 6.0
var _lantern: Node3D
var _skeleton: Skeleton3D
var _hand: int
var _enabled_msaa := false
var _office_environment: Environment
var _quay_mask: int
var _office_mask := 0
var _master_mask := 1
var dispatch_closeup := false
var dispatch_chest_position := Vector3.ZERO
var _dispatch_camera_weight := 0.0
var _upper_opacity := 0.0
var _upper_target := 0.0
var _upper_geometry: Array[Node] = []
var _landing_watch_geometry: Array[Node] = []
var _master_geometry: Array[Node] = []
var _alley_blend := 0.0
var _alley_direction := Vector2.ZERO
var _exterior_occluders: Array[GeometryInstance3D] = []
var _location_hidden := false
var _quarters_staging := false
var _quarters_camera_weight := 0.0
var print_study_treatment := true

@onready var _office := $"../Quay/Office"
@onready var _master := $"../People/Shipmaster" as Node3D


func _ready() -> void:
	super._ready()
	overview_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	overview_camera.fov = 46.0
	overview_camera.environment = null
	_quay_mask = overview_camera.cull_mask
	_office_environment = get_world_3d().environment.duplicate() as Environment
	_office_environment.background_mode = Environment.BG_COLOR
	_office_environment.background_color = Color.BLACK
	_office_environment.ambient_light_energy = 0.12
	_set_render_layer(self, OFFICE_SHARED | PLAYER_LAYER)
	_set_render_layer(_office.get_node("GroundFloor"), OFFICE_GROUND)
	var upper_floor := _office.get_node("UpperFloor")
	_set_render_layer(upper_floor, OFFICE_UPPER)
	_upper_geometry = upper_floor.find_children("*", "GeometryInstance3D", true, false)
	_landing_watch_geometry = $"../People/LandingWatch".find_children("*", "GeometryInstance3D", true, false)
	_master_geometry = _master.find_children("*", "GeometryInstance3D", true, false)
	_set_render_layer(_office.get_node("Staircase"), OFFICE_SHARED)
	_set_render_layer(_office.get_node("DiningRoom"), DINING)
	_set_render_layer(_office.get_node("SleepingRoom"), BEDROOM)
	_set_render_layer(_office.get_node("SleepingRoom/BackDoor"), BEDROOM | 1)
	_set_render_layer(_office.get_node("GroundFloor/DiningDoor"), OFFICE_GROUND | DINING)
	_set_render_layer(_office.get_node("DiningRoom/BedroomDoor"), DINING | BEDROOM)
	for group_name in ["WestExterior", "UpperFrontage", "ExteriorWalls", "HarbormastersFrontage", "Door"]:
		var group := _office.get_node_or_null(group_name)
		if group:
			for visual in group.find_children("*", "GeometryInstance3D", true, false):
				_exterior_occluders.append(visual as GeometryInstance3D)
	if get_viewport().msaa_3d == Viewport.MSAA_DISABLED:
		get_viewport().msaa_3d = Viewport.MSAA_2X
		_enabled_msaa = true


func begin_ship_search() -> void:
	if aboard:
		return
	_set_office_view(0)
	aboard = true
	$PlayerMarker.hide()
	_lantern = LANTERN.instantiate()
	add_child(_lantern)
	set_print_study_treatment(print_study_treatment)
	_skeleton = visual_pivot.find_children("*", "Skeleton3D", true, false)[0]
	_hand = _skeleton.find_bone("Wrist_R")
	_update_lantern()
	# Let rooms, ribs and crates recede in perspective as Rook approaches them.
	overview_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	overview_camera.fov = 42.0
	overview_camera.environment = null
	_focus = global_position
	_update_phase_camera()


func set_print_study_treatment(enabled: bool) -> void:
	print_study_treatment = enabled
	if is_instance_valid(_lantern):
		var light := _lantern.get_node("LanternLight") as OmniLight3D
		light.light_energy = 1.7 if enabled else 0.74
		light.omni_range = 1.25 if enabled else 2.65


func set_location_hidden(hidden: bool) -> void:
	_location_hidden = hidden


func set_quarters_staging(active: bool) -> void:
	_quarters_staging = active
	set_interaction_locked(active)
	$PlayerMarker.visible = not active


func stage_quarters_step(at: Vector3, look_toward: Vector3, weight: float, delta: float) -> void:
	var step := at - global_position
	step.y = 0.0
	velocity = step.limit_length(3.4 * delta) / delta
	velocity.y = -2.0
	move_and_slide()
	velocity.y = 0.0
	_update_facing(velocity if velocity.length_squared() > 0.01 else look_toward - global_position)
	_update_visual_turn(delta)
	_update_animation(delta, false)
	velocity = Vector3.ZERO
	_quarters_camera_weight = weight
	_frame_quay()


func _physics_process(delta: float) -> void:
	if not _quarters_staging:
		super._physics_process(delta)


func _uses_distance_gait() -> bool:
	return not _quarters_staging and super._uses_distance_gait()


func _exit_tree() -> void:
	if _enabled_msaa:
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED


func _process(_delta: float) -> void:
	if aboard:
		_update_lantern()
	else:
		_update_office_actors()
		_update_upper_fade(_delta)
		_update_exterior_occlusion(_delta)


func _update_lantern() -> void:
	# Only follow the wrist position. A weighted oil lantern hangs upright as the wing turns.
	var wrist := _skeleton.to_global(_skeleton.get_bone_global_pose(_hand).origin)
	_lantern.global_position = wrist + visual_pivot.global_basis.z.normalized() * 0.213 - Vector3.UP * 0.068
	_lantern.rotation.y = visual_pivot.rotation.y
	_lantern.rotation.z = clampf(-velocity.dot(visual_pivot.global_basis.x.normalized()) * 0.03, -0.14, 0.14)


func _update_phase_camera() -> void:
	if overview_camera == null:
		return
	if not aboard:
		_frame_quay()
		return
	var at := global_position
	# The deck establishes the mast and hatch. Below, ease closer to read the tags.
	var inside := smoothstep(3.5, 7.0, at.x)
	var cabin := smoothstep(21.0, 24.0, at.x)
	var offset := Vector3(2.15, 4.0, 7.5).lerp(Vector3(1.65, 2.4, 6.15), inside)
	offset = offset.lerp(Vector3(1.2, 2.2, 5.0), cabin)
	var lead := Vector3(velocity.x, 0, velocity.z) * 0.15
	var target := at + Vector3(0.45, 0.32, -0.35) + lead
	_focus = _focus.lerp(target, 1.0 - exp(-7.5 * get_physics_process_delta_time()))
	overview_camera.global_position = _focus + offset
	overview_camera.look_at(_focus)


func _frame_quay() -> void:
	var at := global_position
	var inside := OFFICE.contains(at)
	var floor_mask := 0
	if inside:
		# Reveal the writing room near the top of the stair. The margin keeps
		# the view steady as Rook moves across the edge of the landing.
		var upper_height := 2.68 if _office_mask == OFFICE_UPPER else OFFICE.UPPER_CAMERA_ENTRY_HEIGHT
		floor_mask = OFFICE_UPPER if at.y >= upper_height else OFFICE_GROUND
	var peek := OFFICE.stair_peek_weight(at) if floor_mask == OFFICE_GROUND else 0.0
	_upper_target = 1.0 if floor_mask == OFFICE_UPPER else 0.68 * peek
	_set_office_view(floor_mask)
	if floor_mask == OFFICE_GROUND:
		var dining_open: bool = absf(_office.get_node("GroundFloor/DiningDoor").rotation.y) > 0.5
		var bedroom_open: bool = absf(_office.get_node("DiningRoom/BedroomDoor").rotation.y) > 0.5
		var room_mask := OFFICE_GROUND
		if at.x < -21.65:
			room_mask = BEDROOM | (DINING if bedroom_open else 0)
			if bedroom_open and dining_open:
				room_mask |= OFFICE_GROUND
		elif at.x < OFFICE.WEST:
			room_mask = DINING | (OFFICE_GROUND if dining_open else 0) | (BEDROOM if bedroom_open else 0)
		else:
			room_mask = OFFICE_GROUND | (DINING if dining_open else 0)
			if dining_open and bedroom_open:
				room_mask |= BEDROOM
		overview_camera.cull_mask = OFFICE_SPEECH | PLAYER_LAYER | room_mask
		if room_mask & OFFICE_GROUND:
			overview_camera.cull_mask |= OFFICE_SHARED
		if _upper_opacity > 0.0 or _upper_target > 0.0:
			overview_camera.cull_mask |= OFFICE_UPPER
	quay_intro = 0.0 if velocity.length() > 1.0 or interaction_locked else maxf(0.0, quay_intro - get_physics_process_delta_time())
	var wide := 0.0 if inside else smoothstep(0.0, 2.0, quay_intro)
	var near_south_wall := smoothstep(12.0, 16.6, at.z)
	var offset := Vector3(2.25, 4.0 + 2.4 * near_south_wall, 7.55)
	var overhead := 0.0
	if inside:
		offset = Vector3(2.9, 8.6, 4.0)
	else:
		# Blend proximity to each actual footprint, including both sides of
		# the kitchen corners. No footprint boundary changes the target abruptly.
		var wing_rear := _rear_alley_weight(at, OFFICE.WING_WEST, OFFICE.WEST, OFFICE.REAR)
		var main_rear := _rear_alley_weight(at, OFFICE.WEST, OFFICE.EAST, OFFICE.REAR)
		var kitchen_rear := _rear_alley_weight(at, OFFICE.KITCHEN_WEST, OFFICE.KITCHEN_EAST, OFFICE.KITCHEN_REAR)
		var rear_alley := maxf(maxf(wing_rear, main_rear), kitchen_rear)
		var west_distance: float = OFFICE.WING_WEST - at.x
		var west_alley := (1.0 - smoothstep(0.4, 3.5, maxf(west_distance, 0.0)))
		west_alley *= 1.0 - smoothstep(0.0, 2.5, maxf(OFFICE.REAR - at.z, at.z - OFFICE.FRONT))
		west_alley *= smoothstep(-1.0, 0.0, west_distance)
		var dt := get_physics_process_delta_time()
		var ease := 1.0 - exp(-4.0 * dt)
		_alley_blend = lerpf(_alley_blend, maxf(rear_alley, west_alley), ease)
		_alley_direction = _alley_direction.lerp(Vector2(west_alley, rear_alley), ease)
		overhead = _alley_blend
		var alley_offset := Vector3(-0.22 * _alley_direction.x, 9.7, -0.45 * _alley_direction.y)
		offset = offset.lerp(alley_offset, overhead)
	if inside:
		var ease := 1.0 - exp(-4.0 * get_physics_process_delta_time())
		_alley_blend = lerpf(_alley_blend, 0.0, ease)
		_alley_direction = _alley_direction.lerp(Vector2.ZERO, ease)
	var lead := Vector3(velocity.x, 0, velocity.z) * 0.18
	var target := at + Vector3(-0.85 * peek, 0.34 + 0.45 * peek, lerpf(-0.92, 0, overhead)) + lead
	_focus = _focus.lerp(target, 1.0 - exp(-6.5 * get_physics_process_delta_time()))
	var focus := _focus.lerp(Vector3(-2.0, 1.2, 7.0), wide)
	var eye := focus + (offset * (follow_size / 11.1)).lerp(Vector3(14, 28, 39), wide)
	if _quarters_camera_weight > 0.0:
		focus = focus.lerp(Vector3(-6.46, 0.84, 2.95), _quarters_camera_weight)
		eye = eye.lerp(Vector3(-4.08, 3.5, 7.48), _quarters_camera_weight)
	var closeup := inside and dispatch_closeup
	_dispatch_camera_weight = move_toward(_dispatch_camera_weight, 1.0 if closeup else 0.0, get_physics_process_delta_time() * 3.6)
	var chest_weight := smoothstep(0.0, 1.0, _dispatch_camera_weight)
	focus = focus.lerp(dispatch_chest_position + Vector3(0.0, 0.25, 0.28), chest_weight)
	eye = eye.lerp(dispatch_chest_position + Vector3(0.70, 1.66, 1.82), chest_weight)
	if not inside:
		# Keep the exterior lens and its near plane above the roof as the
		# follow camera passes over the building.
		var main_overhang := maxf(maxf(OFFICE.WEST - eye.x, eye.x - OFFICE.EAST),
			maxf(OFFICE.REAR - eye.z, eye.z - OFFICE.FRONT))
		var wing_overhang := maxf(maxf(OFFICE.WING_WEST - eye.x, eye.x - OFFICE.WEST),
			maxf(OFFICE.REAR - eye.z, eye.z - OFFICE.FRONT))
		var kitchen_overhang := maxf(maxf(OFFICE.KITCHEN_WEST - eye.x, eye.x - OFFICE.KITCHEN_EAST),
			maxf(OFFICE.KITCHEN_REAR - eye.z, eye.z - OFFICE.REAR))
		var main_clearance := 1.0 - smoothstep(0.55, 2.5, main_overhang)
		var low_clearance := maxf(1.0 - smoothstep(0.55, 2.5, wing_overhang),
			1.0 - smoothstep(0.55, 2.5, kitchen_overhang))
		var roof_height := maxf(lerpf(0.0, OFFICE.ROOF_PEAK + 0.55, main_clearance),
			lerpf(0.0, OFFICE.WING_ROOF_PEAK + 0.55, low_clearance))
		eye.y = maxf(eye.y, roof_height)
	overview_camera.global_position = eye
	# Keep a stable screen-right axis even when the lens crosses overhead.
	# Changing look_at's up vector near vertical can roll or flip the camera.
	var back := (eye - focus).normalized()
	var right := Vector3(0.958, 0.0, -0.286).slide(back).normalized()
	var screen_up := back.cross(right).normalized()
	overview_camera.global_basis = Basis(right, screen_up, back).orthonormalized()


func _rear_alley_weight(at: Vector3, west: float, east: float, rear: float) -> float:
	var distance := rear - at.z
	var along := 1.0 - smoothstep(0.0, 2.5, maxf(west - at.x, at.x - east))
	return along * smoothstep(-1.0, 0.0, distance) * (1.0 - smoothstep(0.5, 5.0, maxf(distance, 0.0)))


func _update_exterior_occlusion(delta: float) -> void:
	if overview_camera == null:
		return
	var from := overview_camera.global_position
	var to := global_position + Vector3.UP * 0.45
	for visual in _exterior_occluders:
		if not is_instance_valid(visual):
			continue
		var obscures := false
		if not aboard and _office_mask == 0 and (visual.layers & overview_camera.cull_mask) != 0:
			var inverse := visual.global_transform.affine_inverse()
			# Include Rook's head and feet so the whole character remains legible.
			var bounds := visual.get_aabb().grow(0.18)
			obscures = bounds.intersects_segment(inverse * from, inverse * to) or bounds.intersects_segment(inverse * from, inverse * (to + Vector3.UP * 0.55))
		# Clear an obstruction immediately; ease it back in once the view opens.
		visual.transparency = 1.0 if obscures else move_toward(visual.transparency, 0.0, delta * 2.5)


func _set_office_view(floor_mask: int) -> void:
	if floor_mask == _office_mask:
		return
	var was_inside := _office_mask != 0
	_office_mask = floor_mask
	var inside := floor_mask != 0
	overview_camera.cull_mask = (OFFICE_SHARED | OFFICE_SPEECH | floor_mask) if inside else _quay_mask
	overview_camera.environment = _office_environment if inside else null
	if inside and not was_inside:
		_set_render_layer($"../People/TeaWatch", OFFICE_GROUND)
		_set_render_layer($"../People/LandingWatch", OFFICE_UPPER)
	_update_office_actors()
	if not inside:
		_upper_opacity = 0.0
		_upper_target = 0.0
	if inside != was_inside:
		_apply_upper_opacity()
		office_view_changed.emit(inside)


func _update_office_actors() -> void:
	var mask := 1
	if OFFICE.contains(_master.global_position):
		mask = OFFICE_UPPER if _master.global_position.y >= OFFICE.UPPER_HEIGHT - 0.2 else OFFICE_GROUND
	if mask != _master_mask:
		_master_mask = mask
		_set_render_layer(_master, mask)
		_fade_geometry(_master_geometry, _upper_opacity if mask == OFFICE_UPPER and _office_mask != 0 else 1.0)
	var speech := _master.get_node("Speech") as Label3D
	speech.layers = Cutaway.FEEDBACK_MASK if _office_mask == 0 else OFFICE_SPEECH
	speech.visible = _office_mask == 0 or _office_mask == mask


func _update_upper_fade(delta: float) -> void:
	if _upper_opacity == _upper_target:
		return
	_upper_opacity = move_toward(_upper_opacity, _upper_target, delta * 2.8)
	_apply_upper_opacity()
	if _office_mask == OFFICE_GROUND and _upper_opacity == 0.0:
		overview_camera.cull_mask &= ~OFFICE_UPPER


func _apply_upper_opacity() -> void:
	var opacity := _upper_opacity if _office_mask != 0 else 1.0
	_fade_geometry(_upper_geometry, opacity)
	_fade_geometry(_landing_watch_geometry, opacity)
	if _master_mask == OFFICE_UPPER:
		_fade_geometry(_master_geometry, opacity)


func _fade_geometry(geometry: Array[Node], opacity: float) -> void:
	for visual in geometry:
		if not is_instance_valid(visual):
			continue
		visual.transparency = 1.0 - opacity


func _set_render_layer(root: Node, mask: int) -> void:
	for visual: VisualInstance3D in root.find_children("*", "VisualInstance3D", true, false):
		if (visual.layers & (Cutaway.FEEDBACK_MASK | OFFICE_SPEECH)) == 0:
			visual.layers = mask
