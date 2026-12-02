extends Node2D

enum Phase { BITE, SAIL, READY, WINDUP, THROW, WAIT, REEL, HOLD, RELEASE, STOW }

const WINDUP_TIME := 0.46
const THROW_TIME := 0.76
const REEL_TIME := 2.15
const STOW_TIME := 0.55
const REST_TIP := Vector2(234, -79)
const BACK_TIP := Vector2(-76, -179)
const RELEASE_TIP := Vector2(168, -155)
const STOW_TIP := Vector2(89, -42)
const HANDOFF := Vector2(103, -44)
const FLOAT_DISTANCE := 309.0

const INK := Color("#2a2a2b")
const PAPER := Color("#c2bdb7")
const FRAME := Vector2(1440, 810)
const ROOK_RECT := Rect2(-95, -171, 190, 190)
const ROOK_SHADER := preload("res://Modules/Gameplay/Sailing/rook_preview.gdshader")
var phase := Phase.BITE
var boat_x := 520.0
var clock := 0.0
var state_time := 0.0
var use_pad := false
var capture_path := ""
var waves: Array[Vector4] = []
var rook_skeleton: Skeleton3D
var rod_wrist: int
var rod_arm: int
var base_arm: Quaternion
var boat_speed := 0.0
var sail_open := 0.0
var tip := REST_TIP
var line_end := Vector2(FLOAT_DISTANCE, 15)
var slack := 10.0
var curl := 0.0
var rod_alpha := 1.0
var float_alpha := 1.0
var fish_alpha := 0.0
var fish_pos := HANDOFF
var stow_tip := REST_TIP
var stow_end := line_end
var stow_slack := 0.0
var stow_curl := 0.0
var stow_float_alpha := 0.0
var stow_fish_alpha := 0.0
var stow_rod_alpha := 0.0
var reel_start_depth := -4.0
var arm_angle := 0.0
var stow_arm_angle := 0.0
var hud_fade: Tween
var requested_prompts := -1
@onready var rook_viewport: SubViewport = $RookViewport
@onready var prompts: VBoxContainer = $HUD/Prompts


func _ready() -> void:
	var rook := $RookViewport/Rook
	var mesh: MeshInstance3D = rook.find_child("Theif_Mesh_Rig", true, false)
	rook_skeleton = rook.find_child("Skeleton3D", true, false)
	rod_wrist = rook_skeleton.find_bone("Wrist_R")
	for surface in mesh.mesh.get_surface_count():
		var material := ShaderMaterial.new()
		material.shader = ROOK_SHADER
		material.set_shader_parameter("ink", INK)
		material.set_shader_parameter("paper", PAPER)
		material.set_shader_parameter("light_surface", surface == 1)
		mesh.set_surface_override_material(surface, material)
	var animation: AnimationPlayer = rook.find_child("AnimationPlayer", true, false)
	animation.play("Skeleton|Walk_HoldLantern")
	animation.seek(0.32, true)
	animation.pause()
	rod_arm = rook_skeleton.find_bone("Arm_R2")
	base_arm = rook_skeleton.get_bone_pose_rotation(rod_arm)

	var rng := RandomNumberGenerator.new()
	rng.seed = 117
	for i in 290:
		var y := rng.randf_range(437, 830)
		waves.append(Vector4(rng.randf_range(-40, 1440), y, rng.randf_range(4, 100), rng.randf()))
	waves.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.y < b.y)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture_path = arg.trim_prefix("--capture=")
	get_viewport().size_changed.connect(_layout)
	_layout()
	_update_tackle()
	_refresh_hud()
	if not capture_path.is_empty():
		_capture.call_deferred()


func _layout() -> void:
	var viewport := get_viewport_rect().size
	var zoom := minf(viewport.x / FRAME.x, viewport.y / FRAME.y)
	scale = Vector2.ONE * zoom
	position = (viewport - FRAME * zoom) * 0.5
	prompts.scale = scale
	prompts.position = position + Vector2(78, 665) * zoom


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventKey:
		var next_device := event is InputEventJoypadButton
		if use_pad != next_device:
			use_pad = next_device
			_refresh_hud()
	if event.is_action_pressed("secondary_action") and phase not in [Phase.SAIL, Phase.STOW]:
		_set_phase(Phase.STOW)
	elif event.is_action_pressed("interact"):
		match phase:
			Phase.BITE: _set_phase(Phase.REEL)
			Phase.SAIL, Phase.READY: _set_phase(Phase.WINDUP)


func _process(delta: float) -> void:
	if not capture_path.is_empty():
		return
	clock += delta
	var remaining := delta
	# Carry leftover time into the next step so the sequence runs at any frame rate.
	while remaining > 0.0:
		var duration := _phase_duration()
		if duration < 0.0 or state_time + remaining < duration:
			state_time += remaining
			break
		remaining -= maxf(0.0, duration - state_time)
		state_time = duration
		_update_tackle()
		match phase:
			Phase.WINDUP: _set_phase(Phase.THROW)
			Phase.THROW: _set_phase(Phase.WAIT)
			Phase.WAIT: _set_phase(Phase.BITE)
			Phase.REEL: _set_phase(Phase.HOLD)
			Phase.HOLD: _set_phase(Phase.RELEASE)
			Phase.RELEASE: _set_phase(Phase.READY)
			Phase.STOW: _set_phase(Phase.SAIL)
	var sailing := phase in [Phase.SAIL, Phase.STOW]
	var target_speed := 24.0 + 104.0 * Input.get_axis("move_left", "move_right") if sailing else 0.0
	boat_speed = move_toward(boat_speed, target_speed, 115.0 * delta)
	boat_x = clampf(boat_x + boat_speed * delta, 275, 885)
	sail_open = move_toward(sail_open, 1.0 if sailing else 0.0, delta / 0.85)
	_update_tackle()
	queue_redraw()


func _phase_duration() -> float:
	match phase:
		Phase.WINDUP: return WINDUP_TIME
		Phase.THROW: return THROW_TIME
		Phase.WAIT: return 4.0
		Phase.REEL: return REEL_TIME
		Phase.HOLD: return 0.80
		Phase.RELEASE: return 0.63
		Phase.STOW: return STOW_TIME
	return -1.0


func _set_phase(next: Phase) -> void:
	if next == Phase.STOW:
		stow_tip = tip
		stow_end = line_end
		stow_slack = slack
		stow_curl = curl
		stow_float_alpha = float_alpha
		stow_fish_alpha = fish_alpha
		stow_rod_alpha = rod_alpha
		stow_arm_angle = arm_angle
	elif next == Phase.REEL:
		reel_start_depth = line_end.y - (585.0 - _boat_y())
	phase = next
	state_time = 0
	_update_tackle()
	_refresh_hud(true)
	queue_redraw()


func _refresh_hud(animate := false) -> void:
	var prompt_set := 0
	match phase:
		Phase.BITE: prompt_set = 1
		Phase.READY: prompt_set = 2
		Phase.SAIL: prompt_set = 3
		Phase.STOW: prompt_set = 4
	if animate and prompt_set == requested_prompts:
		return
	requested_prompts = prompt_set
	if hud_fade:
		hud_fade.kill()
	if not animate:
		_build_prompts()
		prompts.modulate.a = 1.0
		return
	hud_fade = create_tween()
	hud_fade.tween_property(prompts, "modulate:a", 0.0, 0.10)
	hud_fade.tween_callback(_build_prompts)
	hud_fade.tween_property(prompts, "modulate:a", 1.0, 0.18)


func _build_prompts() -> void:
	for child in prompts.get_children():
		prompts.remove_child(child)
		child.queue_free()
	var interact := "○" if use_pad else "E"
	match phase:
		Phase.BITE: _prompt(interact, "REEL IN", true)
		Phase.READY, Phase.SAIL: _prompt(interact, "CAST LINE")
	if phase not in [Phase.SAIL, Phase.STOW]:
		_prompt("△" if use_pad else "Q", "RESUME SAILING")


func _prompt(key: String, caption: String, active := false) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var badge := Label.new()
	badge.text = key
	badge.custom_minimum_size = Vector2(42, 38)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 22)
	badge.add_theme_color_override("font_color", INK if active else PAPER)
	var border := StyleBoxFlat.new()
	border.bg_color = PAPER if active else INK
	border.border_color = PAPER
	border.set_border_width_all(2)
	border.set_corner_radius_all(7)
	badge.add_theme_stylebox_override("normal", border)
	row.add_child(badge)
	var label := Label.new()
	label.text = caption
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 21)
	label.add_theme_color_override("font_color", PAPER)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 7)
	row.add_child(label)
	prompts.add_child(row)


func _capture() -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var screenshot := get_viewport().get_texture().get_image()
	screenshot.resize(1440, 810, Image.INTERPOLATE_LANCZOS)
	var error := screenshot.save_png(capture_path)
	print("Gameplay frame capture: ", error_string(error))
	get_tree().quit(error)


func _boat_y() -> float:
	return 566.0 + sin(clock * 1.2) * 3.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, FRAME), INK)
	_draw_shore()
	_draw_water()
	_draw_boat(Vector2(boat_x, _boat_y()))


func _poly(points: Array, color: Color) -> void:
	var vertices := PackedVector2Array()
	for i in range(0, points.size(), 2):
		vertices.append(Vector2(points[i], points[i+1]))
	draw_colored_polygon(vertices, color)


func _star(at: Vector2, radius: float) -> void:
	var polygon := PackedVector2Array()
	for i in 8:
		var angle := i * TAU / 8.0
		var length := radius if i % 2 == 0 else radius * 0.22
		polygon.append(at + Vector2(sin(angle) * 0.79, cos(angle)) * length)
	draw_colored_polygon(polygon, PAPER)


func _draw_shore() -> void:
	for point in [Vector3(128, 122, 9), Vector3(181, 80, 2), Vector3(201, 102, 4), Vector3(365, 192, 3), Vector3(455, 128, 6), Vector3(604, 87, 4), Vector3(632, 107, 2), Vector3(864, 131, 3), Vector3(961, 74, 7), Vector3(1011, 92, 3), Vector3(1250, 176, 3), Vector3(1346, 110, 10)]:
		_star(Vector2(point.x, point.y), point.z)
	_poly([0,301, 59,246, 108,271, 141,324, 176,327, 211,378, 286,417, 361,439, 0,439], PAPER)
	_poly([0,327, 59,246, 56,307, 96,292, 129,340, 161,353, 176,327, 178,376, 264,422, 361,439, 0,439], INK)
	_poly([0,401, 53,368, 75,375, 49,386, 122,385, 171,406, 116,403, 71,413, 0,416], PAPER)
	_poly([970,438, 1037,406, 1101,396, 1164,357, 1202,346, 1253,304, 1292,318, 1320,262, 1390,233, 1440,240, 1440,440], PAPER)
	_poly([985,438, 1070,417, 1112,414, 1174,377, 1217,369, 1253,304, 1250,354, 1292,318, 1303,360, 1339,303, 1390,233, 1365,338, 1440,280, 1440,440], INK)
	for x in [1090, 1116, 1144, 1172]:
		var y := 396.0 - (float(x) - 1090.0) * 0.33
		draw_rect(Rect2(x, y, 20, 439 - y), INK)
		draw_rect(Rect2(x + 4, y + 8, 4, 6), PAPER)
		draw_rect(Rect2(x + 13, y + 8, 4, 6), PAPER)
	draw_line(Vector2(1032, 437), Vector2(1440, 437), PAPER, 2)
	_star(Vector2(1093, 326), 11)
	draw_string(ThemeDB.fallback_font, Vector2(1112, 333), "FISH STEPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, PAPER)


func _draw_water() -> void:
	for wave in waves:
		var depth := (wave.y - 420.0) / 410.0
		var x := fposmod(wave.x + sin(clock * 0.65 + wave.w * 9.0) * 9 * depth + 65, 1510) - 65
		var y := wave.y
		var length := wave.z * (0.35 + depth * 0.86)
		if (x < 330 and y > 650) or (x > 475 and x < 900 and y > 470 and y < 629 and wave.w < 0.77):
			continue
		var thickness := 1 + depth * 2
		_poly([x,y, x+length*0.72,y-thickness, x+length,y, x+length*0.18,y+thickness], PAPER)
	if phase in [Phase.BITE, Phase.WAIT]:
		var float_pos := Vector2(boat_x + FLOAT_DISTANCE, 585)
		var spread := 1.0 + sin(clock * 3.0) * 0.10
		_ripple(float_pos, Vector2(29, 7) * spread)
		if phase == Phase.BITE:
			_ripple(float_pos, Vector2(49, 12) * spread)
			_star(float_pos + Vector2(29, -21), 8)
		elif state_time < 0.64:
			_splash(float_pos, state_time / 0.64)
	elif phase == Phase.REEL and state_time < REEL_TIME * 0.73:
		_ripple(Vector2(boat_x, _boat_y()) + line_end + Vector2(10, 4), Vector2(18, 4))
	elif phase == Phase.RELEASE and state_time > 0.38:
		_splash(Vector2(boat_x + 133, 585), (state_time - 0.38) / 0.25)


func _splash(at: Vector2, progress: float) -> void:
	var t := clampf(progress, 0.0, 1.0)
	_ripple(at, Vector2(8, 2).lerp(Vector2(57, 14), t), Color(PAPER, 1.0 - t))
	for side in [-1.0, 1.0]:
		var droplet := at + Vector2(side * t * 24.0, -sin(t * PI) * 24.0)
		draw_circle(droplet, 2.4 * (1.0 - t), Color(PAPER, 1.0 - t), true, -1.0, true)


func _ripple(at: Vector2, radius: Vector2, color := PAPER) -> void:
	var points := PackedVector2Array()
	for i in 41:
		var angle := i * TAU / 40.0
		points.append(at + Vector2(cos(angle), sin(angle)) * radius)
	draw_polyline(points, color, 1.6, true)


func _draw_boat(at: Vector2) -> void:
	draw_set_transform(at)
	_poly([-204,2, -133,-2, -40,2, 109,-6, 163,-17, 140,17, 112,40, 58,47, -126,41, -178,27], PAPER)
	_poly([-191,9, -59,13, 73,9, 150,-10, 132,14, 105,34, 43,41, -119,36, -170,23], INK)
	_poly([-159,23, -58,29, 46,26, 112,15, 91,26, 22,34, -98,34], PAPER)
	draw_line(Vector2(-112, 2), Vector2(-105, -207), PAPER, 4, true)
	draw_line(Vector2(-104, -204), Vector2(-187, 2), PAPER, 1, true)
	_draw_sail()
	draw_texture_rect(rook_viewport.get_texture(), ROOK_RECT, false)
	_draw_tackle()
	draw_set_transform(Vector2.ZERO)


func _draw_sail() -> void:
	var spread := smoothstep(0.0, 1.0, sail_open)
	var clew := Vector2(-98, -52).lerp(Vector2(27, -40 + sin(clock * 2.0) * 4.0), spread)
	var fold := Vector2(-108, -61).lerp(Vector2(-34, -54), spread)
	_poly([-108,-195, -102,-182, clew.x,clew.y, -114,-51], PAPER)
	if spread > 0.01:
		_poly([-106,-185, -106 + 32 * spread,-103, fold.x,fold.y, -109,-57], INK)
	draw_line(Vector2(-128,-43), Vector2(21,-29), PAPER, 4, true)


func _sweep_rod(from: Vector2, to: Vector2, weight: float) -> Vector2:
	var pivot := Vector2(45, -26)
	var start := from - pivot
	var finish := to - pivot
	var angle := lerp_angle(start.angle(), finish.angle(), weight)
	return pivot + Vector2.from_angle(angle) * lerpf(start.length(), finish.length(), weight)


func _update_tackle() -> void:
	var water := Vector2(FLOAT_DISTANCE, 585.0 - _boat_y())
	var settled := water + Vector2(0, -4)
	var t := clampf(state_time / maxf(_phase_duration(), 0.01), 0.0, 1.0)
	var ease := smoothstep(0.0, 1.0, t)
	arm_angle = 0.0
	tip = REST_TIP
	line_end = settled
	slack = 10.0
	curl = 0.0
	rod_alpha = 1.0
	float_alpha = 1.0
	fish_alpha = 0.0
	match phase:
		Phase.SAIL, Phase.READY:
			rod_alpha = 0.0
			float_alpha = 0.0
		Phase.WINDUP:
			tip = _sweep_rod(STOW_TIP, BACK_TIP, ease)
			line_end = tip + Vector2(1, 11)
			slack = 2.0
			rod_alpha = smoothstep(0.0, 0.25, t)
			float_alpha = rod_alpha
			arm_angle = -0.32 * ease
		Phase.THROW:
			var swing := smoothstep(0.0, 0.24, t)
			tip = _sweep_rod(_sweep_rod(BACK_TIP, RELEASE_TIP, swing), REST_TIP, smoothstep(0.24, 1.0, t))
			var flight := clampf((t - 0.24) / 0.76, 0.0, 1.0)
			line_end = tip + Vector2(1, 11)
			if flight > 0.0:
				line_end = (RELEASE_TIP + Vector2(1, 11)).lerp(water + Vector2(0, -8), flight)
				line_end.y -= sin(flight * PI) * 45.0
			slack = lerpf(2.0, 10.0, flight) - sin(flight * PI) * 42.0
			curl = sin(flight * PI) * 17.0
			arm_angle = lerpf(-0.32, 0.25, swing) * (1.0 - smoothstep(0.24, 1.0, t))
		Phase.WAIT:
			line_end = water + Vector2(0, -8 + sin(state_time * 3.0) * 2.0 * sin(t * PI))
		Phase.BITE:
			var dip := smoothstep(0.0, 0.20, state_time) if capture_path.is_empty() else 1.0
			line_end = water + Vector2(0, lerpf(-8.0, -4.0, dip))
		Phase.REEL:
			var surface := smoothstep(0.0, 0.75, t)
			var lift := smoothstep(0.70, 1.0, t)
			var crank := sin(t * TAU * 5.0) * sin(t * PI)
			tip = REST_TIP.lerp(Vector2(143, -130), ease) + Vector2(0, crank * 6.0)
			line_end = (water + Vector2(0, reel_start_depth)).lerp(Vector2(156, water.y - 4.0), surface).lerp(HANDOFF, lift)
			slack = lerpf(10.0, 2.0, ease)
			fish_pos = line_end
			fish_alpha = smoothstep(0.65, 0.86, t)
			float_alpha = 1.0 - fish_alpha
			arm_angle = 0.20 * ease + crank * 0.07
		Phase.HOLD:
			tip = Vector2(143, -130)
			line_end = HANDOFF
			fish_pos = HANDOFF
			slack = 2.0
			fish_alpha = 1.0
			float_alpha = 0.0
			arm_angle = 0.20
		Phase.RELEASE:
			var drop := smoothstep(0.0, 0.61, t)
			fish_pos = HANDOFF.lerp(Vector2(133, water.y), drop) + Vector2(0, -sin(drop * PI) * 14.0)
			fish_alpha = 1.0 - smoothstep(0.45, 0.61, t)
			tip = Vector2(143, -130).lerp(STOW_TIP, ease)
			line_end = HANDOFF.lerp(tip, ease)
			slack = lerpf(2.0, 0.0, ease)
			rod_alpha = 1.0 - smoothstep(0.64, 1.0, t)
			float_alpha = 0.0
			arm_angle = 0.20 * (1.0 - ease)
		Phase.STOW:
			tip = stow_tip.lerp(STOW_TIP, ease)
			line_end = stow_end.lerp(tip, ease)
			slack = stow_slack * (1.0 - ease)
			curl = stow_curl * (1.0 - ease)
			var visible_amount := 1.0 - smoothstep(0.72, 1.0, t)
			rod_alpha = stow_rod_alpha * visible_amount
			float_alpha = stow_float_alpha * visible_amount
			arm_angle = stow_arm_angle * (1.0 - ease)
			fish_alpha = stow_fish_alpha * (1.0 - ease)
	rook_skeleton.set_bone_pose_rotation(rod_arm, base_arm * Quaternion(Vector3.FORWARD, arm_angle))


func _draw_tackle() -> void:
	if rod_alpha <= 0.0:
		return
	var wrist := rook_skeleton.to_global(rook_skeleton.get_bone_global_pose(rod_wrist).origin)
	var pixel := rook_viewport.get_camera_3d().unproject_position(wrist)
	var grip := ROOK_RECT.position + pixel * ROOK_RECT.size / Vector2(rook_viewport.size)
	var rod_curve := grip.lerp(tip, 0.55) + Vector2(0, -9)
	var rod_points := PackedVector2Array()
	var line_points := PackedVector2Array()
	for i in 25:
		var t := i / 24.0
		var weight := sin(t * PI)
		rod_points.append(grip.lerp(rod_curve, t).lerp(rod_curve.lerp(tip, t), t))
		var offset := Vector2(curl * weight, slack * weight + curl * sin(t * TAU) * weight)
		line_points.append(tip.lerp(line_end, t) + offset)
	draw_polyline(rod_points, Color(PAPER, rod_alpha), 3.0, true)
	draw_polyline(line_points, Color(PAPER, rod_alpha), 1.4, true)
	if float_alpha > 0.0:
		draw_circle(line_end, 4.5, Color(PAPER, float_alpha), true, -1.0, true)
	if fish_alpha > 0.0:
		var tail := sin(clock * 30.0) * 2.0
		draw_set_transform(fish_pos + Vector2(boat_x, _boat_y()))
		_poly([0,0, 8,6, 5,16, 1,20, 8+tail,25, -6+tail,25, -2,20, -7,12, -6,5], Color(PAPER, fish_alpha))
