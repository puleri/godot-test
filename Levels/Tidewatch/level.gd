extends Node3D

const Dock = preload("res://Levels/Tidewatch/dock.gd")
const HUD = preload("res://Levels/Tidewatch/hud.gd")
const InkFog = preload("res://Levels/Tidewatch/ink_fog.gd")
const HOUND_CONTOUR = preload("res://Levels/Tidewatch/hound_ink_contour.gdshader")
const SHOT_RANGE := 8.5
const SHOT_SPEED := 31.0
const GLASS_RADIUS := 6.5
const WINCH_REACH := 0.9
const PROP_REACH := 0.65
const GRAPPLE_RANGE := 5.5
const BELL_RADIUS := 16.0
const UNDETECTED_POINTS := 100

@export var authored_dock: Node3D
@export var escape_marker: Marker3D

@onready var player: CharacterBody3D = $Player
@onready var sensor: StealthExposureSensor = $Player/ExposureSensor
@onready var camera: Camera3D = $Camera
var dock: Node3D
var hud: CanvasLayer
var fog: InkFog
var lever_pulled := false
var escaped := false
var caught := false
var _shot_cooldown := 0.0
var _mouse_shot := Vector3.INF
var _keyboard_shot := false
var _interact := false
var _door_sound: AudioStreamPlayer3D
var _glass_sound: AudioStreamPlayer3D
var _bell_sound: AudioStreamPlayer3D
var _sprint_steps := 0
var _hide_approaches: Dictionary = {}
var _scored_guards: Dictionary = {}
var _grapple_requested := false
var _grapple_route: Array[Vector3] = []
var _rope: MeshInstance3D
var _bell_swing: Tween

@onready var alcove: Node3D = $StealthProps/HidingAlcove
@onready var drain_entry: Node3D = $StealthProps/DrainEntry
@onready var drain_exit: Node3D = $StealthProps/DrainExit
@onready var grapple_anchor: Node3D = $StealthProps/GrappleAnchor
@onready var bell: StaticBody3D = $StealthProps/BrassBell


func _ready() -> void:
	get_window().content_scale_size = Vector2i(1440, 810)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	dock = authored_dock
	if dock == null:
		dock = Dock.new()
		dock.name = "Drydock"
		add_child(dock)
		dock.build()
		# Keep each Hound on the ground of its own bay. Rook alone uses the platforms.
		_navigation_strip(4.35, 16.25)
		_navigation_strip(18.55, 24.35, -2.22)
	_door_sound = _spatial_sound(preload("res://Music/FX/knock1.mp3"), -13.0)
	_glass_sound = _spatial_sound(_glass_clip(), -10.0)
	_bell_sound = _spatial_sound(_bell_clip(), -13.0)
	sensor.refresh_lights()
	player.noise_emitted.connect(_on_noise)
	fog = InkFog.new()
	fog.name = "InkFog"
	add_child(fog)
	var shutters: Array[Node3D] = []
	shutters.assign(dock.lean_doors)
	shutters.append(dock.escape_gate)
	fog.setup(camera, shutters)
	_update_haze(0.0)
	hud = HUD.new()
	add_child(hud)
	var contour := ShaderMaterial.new()
	contour.shader = HOUND_CONTOUR
	for guard in $Guards.get_children():
		for mesh: MeshInstance3D in guard.get_node("VisualPivot").find_children("*", "MeshInstance3D", true, false):
			mesh.material_overlay = contour
	await get_tree().physics_frame
	for guard in $Guards.get_children():
		guard.navigation_ready = true
		guard.player_caught.connect(_on_caught)
		# Keep the shared indicator with the guard in the side-on camera.
		guard._state_label.position.y = 1.23
		guard._state_label.pixel_size = 0.0057


func _physics_process(delta: float) -> void:
	if escaped or caught:
		return
	_shot_cooldown = maxf(0.0, _shot_cooldown - delta)
	if not _is_sprinting() or is_zero_approx(player.velocity.x):
		_sprint_steps = 0
	if _grapple_requested:
		if player.drain_exit != null:
			_leave_drain()
		elif _can_grapple():
			_start_grapple()
	_grapple_requested = false
	if not _grapple_route.is_empty():
		_advance_grapple(delta)
	elif not player.concealed:
		if _mouse_shot.is_finite():
			_fire(_mouse_shot)
		elif _keyboard_shot:
			var target := _nearest_target()
			if target != null:
				_fire(target.global_position)
	_mouse_shot = Vector3.INF
	_keyboard_shot = false
	if _interact:
		_interact = false
		_use_interact()
	if player.concealed and player.drain_exit == null:
		_check_guard_passes()
	if _can_finish_at_exit():
		escaped = true
		player.set_interaction_locked(true)
	if player.position.y < -4.0:
		_on_caught()


func _can_finish_at_exit() -> bool:
	var exit_x := escape_marker.global_position.x if escape_marker != null else 35.6
	return lever_pulled and player.global_position.x > exit_x


func _process(delta: float) -> void:
	if hud == null:
		return
	_update_haze(delta)
	hud.update_display(sensor, player.concealed)
	player.update_shade(not player.concealed and sensor.exposure <= sensor.hidden_threshold)
	hud.set_interaction_hint(_interaction_hint() if not escaped and not caught else "")
	if escaped:
		hud.show_result("Across at low tide", "Floodgate raised. Rook reached the east quay.")
	elif caught:
		hud.show_result("The watch caught Rook", "Use shade and height to break pursuit.")


func _update_haze(delta: float) -> void:
	fog.update_view(player.global_position.x, player.lean_door, delta)
	for guard in $Guards.get_children():
		guard.show_through_haze(fog.hound_visibility_at(guard.global_position.x))


func pause_control_lines() -> PackedStringArray:
	return PackedStringArray([
		"A / D / Left / Right / Stick  •  Move and lean",
		"Space / Cross  •  Jump",
		"Ctrl / R1  •  Sprint     Shift / L1  •  Quiet walk",
		"Click / F / Square  •  Slingshot",
		"E / Circle  •  Interact     Q / Triangle  •  Grapple",
	])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and not event.is_echo():
		get_tree().reload_current_scene()
		return
	if escaped or caught or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var assisted := _hover_target(event.position)
		_mouse_shot = assisted.global_position if assisted != null else _aim_point(event.position)
	elif (event is InputEventKey and event.physical_keycode == KEY_F) or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_X):
		_keyboard_shot = true
	elif event.is_action_pressed("interact"):
		_interact = true
	elif event.is_action_pressed("secondary_action"):
		_grapple_requested = true


func _try_winch() -> void:
	if lever_pulled or not _at_winch():
		return
	lever_pulled = true
	dock.escape_gate.open()
	dock.signal_gate_open()
	_door_sound.global_position = dock.escape_gate.global_position
	_door_sound.play()


func _at_winch() -> bool:
	var feet := player.global_position - Vector3.UP * 0.47
	return feet.distance_to(dock.winch.global_position) <= WINCH_REACH and player.is_on_floor()


func _aim_point(screen: Vector2) -> Vector3:
	var ray := camera.project_ray_normal(screen)
	var origin := camera.project_ray_origin(screen)
	return origin - ray * origin.z / ray.z


func _shot_origin() -> Vector3:
	return player.position + Vector3(player.lean_reach, 0.50, 0.0)


func _cast_shot(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, to, 1 | 8)
	)


func _hover_target(screen: Vector2) -> StaticBody3D:
	var chosen: StaticBody3D
	var radius := 27.0
	for target: StaticBody3D in dock.lamps + [bell]:
		if target.collision_layer == 0 or not fog.can_see_x(target.global_position.x):
			continue
		if camera.is_position_behind(target.global_position):
			continue
		var distance := screen.distance_to(camera.unproject_position(target.global_position))
		if distance < radius:
			chosen = target
			radius = distance
	return chosen


func _nearest_target() -> StaticBody3D:
	var chosen: StaticBody3D
	var distance := SHOT_RANGE
	var from := _shot_origin()
	for target: StaticBody3D in dock.lamps + [bell]:
		var offset: Vector3 = target.global_position - from
		if target.collision_layer == 0 or not fog.can_see_x(target.global_position.x):
			continue
		if offset.x * player.facing < 0 or offset.length() >= distance:
			continue
		if _cast_shot(from, target.global_position).get("collider") == target:
			chosen = target
			distance = offset.length()
	return chosen


func _fire(point: Vector3) -> void:
	if _shot_cooldown > 0:
		return
	var from := _shot_origin()
	if from.distance_squared_to(point) < 0.04:
		return
	_shot_cooldown = 0.37
	var direction := (point - from).normalized()
	dock.show_slingshot(from, direction, 0.28)
	var to := from + direction * SHOT_RANGE
	var hit := _cast_shot(from, to)
	var end: Vector3 = hit.get("position", to)
	var pellet: MeshInstance3D = dock.box(self, from, Vector3(0.12, 0.08, 0.08), Dock.GOLD, false, true)
	var flight := create_tween()
	flight.tween_property(pellet, "position", end, from.distance_to(end) / SHOT_SPEED)
	flight.tween_callback(pellet.queue_free)
	var lamp := hit.get("collider") as StaticBody3D
	if lamp in dock.lamps:
		flight.tween_callback(_break_lamp.bind(lamp))
	elif lamp == bell:
		flight.tween_callback(_ring_bell)


func _break_lamp(lamp: StaticBody3D) -> void:
	if lamp.collision_layer == 0 or escaped or caught:
		return
	lamp.collision_layer = 0
	lamp.get_node("Light").hide()
	lamp.get_node("Bulb").hide()
	_glass_sound.global_position = lamp.global_position
	_glass_sound.play()
	var impact := lamp.global_position
	var floor_y: float = lamp.get_meta("noise_floor", 0.0)
	_on_noise(Vector3(impact.x, floor_y, impact.z), GLASS_RADIUS, "BROKEN GLASS")
	_glass_feedback(impact, floor_y)


func _on_noise(at: Vector3, reach: float, kind: String) -> void:
	if caught or escaped:
		return
	for guard in $Guards.get_children():
		guard.hear_sound(at, reach, kind)
	if kind == "FOOTSTEPS" and _is_sprinting():
		_sprint_steps += 1
		if _sprint_steps % 4 == 0:
			_sound_ring(at - Vector3.UP * 0.45, reach)
	elif kind == "LANDING":
		_sound_ring(at - Vector3.UP * 0.45, reach)

func _glass_feedback(at: Vector3, floor_y: float) -> void:
	for i in 7:
		var angle := i * TAU / 7.0
		var shard: MeshInstance3D = dock.box(self, at, Vector3(0.057, 0.10, 0.046), Dock.GOLD, false, true)
		shard.rotation.z = angle
		var offset := Vector3(cos(angle) * 0.68, sin(angle) * 0.47 - 0.52, 0)
		var effect := create_tween()
		effect.tween_property(shard, "position", at + offset, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		effect.tween_callback(shard.queue_free)
	_sound_ring(Vector3(at.x, floor_y, at.z), GLASS_RADIUS)


func _sound_ring(at: Vector3, reach: float) -> void:
	var pulse := MeshInstance3D.new()
	pulse.name = "SoundRing"
	var ring := TorusMesh.new()
	ring.inner_radius = 0.94
	ring.outer_radius = 1.0
	pulse.mesh = ring
	pulse.material_override = dock._material(Dock.PAPER, true).duplicate()
	pulse.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pulse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pulse.position = at + Vector3.UP * 0.04
	pulse.scale = Vector3.ONE * 0.18
	add_child(pulse)
	var spread := create_tween()
	spread.set_parallel()
	spread.tween_property(pulse, "scale", Vector3(reach, 1.0, minf(reach, 2.6)), 0.48)
	spread.tween_property(pulse.material_override, "albedo_color:a", 0.0, 0.48)
	spread.chain().tween_callback(pulse.queue_free)


func _on_caught() -> void:
	caught = true
	_end_grapple()
	player.set_interaction_locked(true)
	for guard in $Guards.get_children():
		guard.active = false


func _navigation_strip(left: float, right: float, back := -0.65) -> void:
	var region := NavigationRegion3D.new()
	var mesh := NavigationMesh.new()
	mesh.vertices = PackedVector3Array([
		Vector3(left, 0, back), Vector3(right, 0, back),
		Vector3(right, 0, 0.65), Vector3(left, 0, 0.65),
	])
	mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	region.navigation_mesh = mesh
	add_child(region)


func _spatial_sound(clip: AudioStream, volume: float) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = clip
	voice.volume_db = volume
	voice.max_distance = 30
	voice.unit_size = 9
	add_child(voice)
	return voice


func _glass_clip() -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var length := 3100
	var pcm := PackedByteArray()
	pcm.resize(length * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1607
	for i in length:
		var t := float(i) / clip.mix_rate
		var crack := rng.randf_range(-0.5, 0.5) * exp(-t * 82)
		var chime := (sin(t * TAU * 2700) + 0.5 * sin(t * TAU * 3510)) * 0.22 * exp(-t * 43)
		pcm.encode_s16(i * 2, int((crack + chime) * 30000))
	clip.data = pcm
	return clip


func _is_sprinting() -> bool:
	return Input.is_action_pressed("sprint") and not Input.is_action_pressed("quiet_walk")


func _near_prop(prop: Node3D) -> bool:
	return player.is_on_floor() and player.global_position.distance_to(prop.global_position) <= PROP_REACH


func _interaction_hint() -> String:
	if not _grapple_route.is_empty():
		return ""
	if player.drain_exit != null:
		return "E / Circle   Climb out     Q / Triangle   Back out"
	if player.concealed:
		return "E / Circle   Leave hiding spot"
	if player.leaning:
		return "E / Circle   Open shutter"
	if player.shutter_ahead(player.facing) != null:
		return HUD.SHUTTER_APPROACH_HINT
	if _near_prop(alcove):
		return "E / Circle   Hide"
	if _near_prop(drain_entry):
		return "E / Circle   Peek through drain"
	if not lever_pulled and _at_winch():
		return "E / Circle   Turn winch"
	if _can_grapple():
		return "Q / Triangle   Grapple"
	return ""


func _use_interact() -> void:
	if not _grapple_route.is_empty():
		return
	var shutter: Node3D = player.shutter_ahead(player.facing)
	if player.drain_exit != null:
		var destination := drain_exit.global_position + Vector3.UP * 0.05
		var landing_pose: Transform3D = player.global_transform
		landing_pose.origin = destination
		if player.test_move(landing_pose, Vector3.UP * 0.02, null, 0.001, true):
			return
		player.global_position = destination
		_leave_drain()
	elif player.concealed:
		player.set_hide_pose(false)
		_hide_approaches.clear()
	elif shutter != null:
		shutter.open()
		_door_sound.global_position = shutter.global_position
		_door_sound.play()
		_on_noise(shutter.global_position, 2.8, "SHUTTER")
	elif _near_prop(alcove) and not _being_pursued():
		player.set_hide_pose(true)
	elif _near_prop(drain_entry):
		player.set_hide_pose(true)
		player.drain_exit = drain_exit
		player.visual_pivot.hide()
	else:
		_try_winch()


func _leave_drain() -> void:
	player.visual_pivot.show()
	player.drain_exit = null
	player.set_hide_pose(false)


func _being_pursued() -> bool:
	for guard: LayeredStealthGuard in $Guards.get_children():
		if guard.active and guard.guard_state == StealthGuard.GuardState.CHASE and guard.player_visible:
			return true
	return false


func _check_guard_passes() -> void:
	for guard: LayeredStealthGuard in $Guards.get_children():
		if _scored_guards.has(guard) or not guard.active:
			continue
		var offset := guard.global_position - player.global_position
		if absf(offset.x) > 2.6 or absf(offset.z) > 2.8 or absf(offset.y) > 1.2 or guard.guard_state == StealthGuard.GuardState.CHASE:
			_hide_approaches.erase(guard)
			continue
		if absf(offset.x) < 0.28:
			continue
		var side := signf(offset.x)
		if not _hide_approaches.has(guard):
			_hide_approaches[guard] = side
		elif _hide_approaches[guard] != side:
			_scored_guards[guard] = true
			hud.add_score(UNDETECTED_POINTS, "Undetected")


func _can_grapple() -> bool:
	if player.concealed or player.leaning or not _grapple_route.is_empty():
		return false
	var from := _shot_origin()
	var target := grapple_anchor.global_position
	if from.distance_to(target) > GRAPPLE_RANGE or from.distance_to(target) < 1.05:
		return false
	return get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, target + Vector3.UP * 0.10, 1)
	).is_empty()


func _start_grapple() -> void:
	var target := grapple_anchor.global_position
	var lift := maxf(player.global_position.y, target.y + 0.16)
	_grapple_route.assign([
		Vector3(player.global_position.x, lift, player.global_position.z),
		Vector3(target.x, lift, target.z), target,
	])
	player.set_interaction_locked(true)
	_rope = dock.box(self, _shot_origin(), Vector3(0.035, 0.035, 1.0), Dock.GOLD, false, true)


func _advance_grapple(delta: float) -> void:
	var next := player.global_position.move_toward(_grapple_route.front(), 11.0 * delta)
	if player.move_and_collide(next - player.global_position) != null:
		_end_grapple()
		return
	if player.global_position.distance_squared_to(_grapple_route.front()) < 0.0001:
		_grapple_route.pop_front()
	if _grapple_route.is_empty():
		_end_grapple()
		return
	var start := _shot_origin()
	var end := grapple_anchor.global_position + Vector3(0, 0.45, -0.79)
	_rope.global_position = (start + end) * 0.5
	_rope.look_at(end)
	_rope.scale.z = start.distance_to(end)


func _end_grapple() -> void:
	if is_instance_valid(_rope):
		_rope.queue_free()
		_rope = null
		player.set_interaction_locked(false)
	_grapple_route.clear()


func _ring_bell() -> void:
	if caught or escaped:
		return
	var at := bell.global_position
	_bell_sound.global_position = at
	_bell_sound.play()
	var swing: Node3D = bell.get_node("Swing")
	if _bell_swing != null and _bell_swing.is_valid():
		_bell_swing.kill()
	swing.rotation.z = 0.24
	_bell_swing = create_tween()
	_bell_swing.tween_property(swing, "rotation:z", -0.16, 0.16)
	_bell_swing.tween_property(swing, "rotation:z", 0.0, 0.32).set_trans(Tween.TRANS_ELASTIC)
	var source := Vector3(at.x, 0.0, at.z)
	_sound_ring(source, BELL_RADIUS)
	var listeners: Array[Node3D] = []
	for guard: LayeredStealthGuard in $Guards.get_children():
		if guard.can_hear_sound(source, BELL_RADIUS):
			listeners.append(guard)
	listeners.sort_custom(func(a: LayeredStealthGuard, b: LayeredStealthGuard) -> bool:
		return a.global_position.distance_squared_to(source) < b.global_position.distance_squared_to(source))
	var investigator: Node3D
	for guard in listeners:
		if investigator == null and guard.can_reach_sound(source):
			guard.hear_sound(source, BELL_RADIUS, "BELL")
			investigator = guard
		else:
			guard.hold_watch(source)


func _bell_clip() -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var bytes := PackedByteArray()
	bytes.resize(11025 * 2)
	for i in 11025:
		var t := i / 22050.0
		var tone := sin(TAU * 740 * t) + 0.35 * sin(TAU * 1170 * t)
		bytes.encode_s16(i * 2, roundi(tone * exp(-9 * t) * 9500))
	clip.data = bytes
	return clip
