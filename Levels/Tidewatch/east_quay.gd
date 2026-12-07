extends "res://Levels/Tidewatch/level.gd"

const EAST_WATCH := preload("res://Levels/Tidewatch/EastQuayWatch.tscn")
const RUNOFF := preload("res://Levels/Tidewatch/runoff.gdshader")
const FacadeReveal := preload("res://Levels/Tidewatch/facade_reveal.gd")
const LOW_SECONDS := 4.0
const WARNING_SECONDS := 1.4
const SURGE_SECONDS := 2.6
const FERRY_SECONDS := 4.8
const FEET_OFFSET := 0.48

@onready var _checkpoint: Marker3D = $EastQuay/Checkpoint
@onready var _surge_start: Marker3D = $EastQuay/SurgeStart
@onready var _surge_end: Marker3D = $EastQuay/SurgeEnd
@onready var _brake: Marker3D = $EastQuay/Brake
@onready var _brake_sign: Label3D = $"EastQuay/Brake/Brake Sign"
@onready var _brake_lever: Node3D = $EastQuay/Brake/Lever
@onready var _ferry: AnimatableBody3D = $EastQuay/Ferry
@onready var _crank: Marker3D = $EastQuay/Ferry/Crank
@onready var _capstan: Node3D = $EastQuay/Ferry/Crank/Handle
@onready var _west_berth: Marker3D = $EastQuay/WestBerth
@onready var _east_berth: Marker3D = $EastQuay/EastBerth
@onready var _sluice_lamp: StaticBody3D = $SluiceLamp
@onready var _facades: FacadeReveal = $FacadeReveal

var checkpoint_reached := false
var surge_phase := "LOW"
var brake_set := false
var ferry_state := "WEST"
var retry_count := 0
var _surge_clock := 0.0
var _ferry_progress := 0.0
var _failure := ""
var _checkpoint_notice := 0.0
var _runoff: MeshInstance3D
var _water_material := ShaderMaterial.new()
var _ferry_sound: AudioStreamPlayer3D
var _brake_lens: StandardMaterial3D


func _ready() -> void:
	escape_marker = $EastQuay/Finish
	_facades.setup(camera, [$"Drydock/Warehouse Shutter", $"Drydock/Pump House Shutter"],
		[$QuayFacades/Warehouse, $QuayFacades/PumpHouse], $BlockPrintLighting/WorldGrade.material)
	super._ready()
	dock.lamps.append(_sluice_lamp)
	_make_runoff()
	_ferry_sound = _spatial_sound(preload("res://Music/FX/DeadLetterLift/cable.wav"), -14.0)
	_ferry_sound.pitch_scale = 0.51
	var lens: MeshInstance3D = $EastQuay/Brake/StatusLens
	_brake_lens = lens.material_override.duplicate()
	lens.material_override = _brake_lens
	_update_brake()


func _update_haze(delta: float) -> void:
	fog.exterior_holds = _facades.update_view(player.lean_door, delta)
	super._update_haze(delta)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if escaped or caught:
		return
	if not checkpoint_reached and lever_pulled and player.position.x >= _checkpoint.position.x:
		checkpoint_reached = true
		_checkpoint_notice = 3.4
	if checkpoint_reached:
		_checkpoint_notice = maxf(0.0, _checkpoint_notice - delta)
		_update_sluice(delta)
	_advance_ferry(delta)


func _process(delta: float) -> void:
	if hud != null:
		if escaped:
			hud.show_result("Across at low tide", "Rook reached the far quay.", "R / Circle   REPLAY")
		elif caught and checkpoint_reached:
			hud.show_result(_failure, "Retry from the east quay landing.", "R / Circle   RETRY")
	super._process(delta)


func _can_finish_at_exit() -> bool:
	return player.is_on_floor() and ferry_state == "EAST" and super._can_finish_at_exit()


func _unhandled_input(event: InputEvent) -> void:
	var retry_pressed := event.is_action_pressed("restart") or event.is_action_pressed("interact")
	if retry_pressed and not event.is_echo():
		if caught and checkpoint_reached:
			_retry_checkpoint.call_deferred()
			return
		if escaped and event.is_action_pressed("interact"):
			get_tree().reload_current_scene()
			return
	super._unhandled_input(event)


func _interaction_hint() -> String:
	if _at_brake() and not brake_set:
		return "E / Circle   Set sluice brake"
	if _at_ferry_controls() and ferry_state == "WEST":
		return "E / Circle   Work the ferry capstan"
	if _at_west_landing() and ferry_state in ["CROSSING", "EAST"]:
		return "E / Circle   Recall ferry"
	if _at_surge_bank():
		match surge_phase:
			"LOW":
				return "Low water  •  Cross now"
			"WARNING", "SURGE":
				return "Sluice rising  •  Wait on the dry ledge"
			"BRAKED":
				return "Sluice braked  •  Crossing clear"
	if _checkpoint_notice > 0.0:
		return "East quay checkpoint  •  Tidewalk below or gantry above"
	return super._interaction_hint()


func _use_interact() -> void:
	if _at_brake() and not brake_set:
		brake_set = true
		_update_brake()
		_door_sound.global_position = _brake.global_position
		_door_sound.play()
	elif _at_ferry_controls() and ferry_state == "WEST":
		ferry_state = "CROSSING"
		_ferry_sound.global_position = _ferry.global_position
		_ferry_sound.play()
	elif _at_west_landing() and ferry_state in ["CROSSING", "EAST"]:
		ferry_state = "RETURNING"
		_ferry_sound.global_position = _ferry.global_position
		_ferry_sound.play()
	else:
		super._use_interact()


func _at_brake() -> bool:
	return player.is_on_floor() and _feet().distance_to(_brake.global_position) <= 0.9


func _at_ferry_controls() -> bool:
	var offset := _feet() - _crank.global_position
	return player.is_on_floor() and absf(offset.x) < 0.9 and absf(offset.y) < 0.15


func _at_west_landing() -> bool:
	var offset := _feet() - _west_berth.global_position
	return player.is_on_floor() and offset.x > -2.9 and offset.x < -1.5 and absf(offset.y) < 0.15


func _at_surge_bank() -> bool:
	var difference := _feet() - _surge_start.global_position
	return difference.x >= -0.95 and difference.x <= 0 and absf(difference.y) < 0.3


func _feet() -> Vector3:
	return player.global_position - Vector3.UP * FEET_OFFSET


func _advance_ferry(delta: float) -> void:
	match ferry_state:
		"CROSSING":
			_ferry_progress = minf(1.0, _ferry_progress + delta / FERRY_SECONDS)
			if _ferry_progress >= 1.0:
				ferry_state = "EAST"
		"RETURNING":
			_ferry_progress = maxf(0.0, _ferry_progress - delta / FERRY_SECONDS)
			if _ferry_progress <= 0.0:
				ferry_state = "WEST"
		_:
			return
	var travel := smoothstep(0.0, 1.0, _ferry_progress)
	_ferry.position = _west_berth.position.lerp(_east_berth.position, travel)
	_capstan.rotation.z = _ferry_progress * TAU * -4.0
	_ferry_sound.global_position = _ferry.global_position
	if ferry_state in ["WEST", "EAST"]:
		_door_sound.global_position = _ferry.global_position
		_door_sound.play()


func _update_brake() -> void:
	_brake_sign.text = "BRAKED" if brake_set else "SLUICE BRAKE"
	_brake_lever.rotation.z = 0.60 if brake_set else -0.35
	_brake_lens.albedo_color = Color("4f7f74") if brake_set else Color("ddbc79")


func _update_sluice(delta: float) -> void:
	var floor_y := _surge_start.position.y
	var water_y := floor_y - 0.21
	if brake_set:
		surge_phase = "BRAKED"
	else:
		_surge_clock = fposmod(_surge_clock + delta, LOW_SECONDS + WARNING_SECONDS + SURGE_SECONDS)
		var rise_time := _surge_clock - LOW_SECONDS
		if rise_time < 0.0:
			surge_phase = "LOW"
		elif rise_time < WARNING_SECONDS:
			surge_phase = "WARNING"
			water_y = floor_y + lerpf(-0.21, -0.03, rise_time / WARNING_SECONDS)
		else:
			surge_phase = "SURGE"
			var surge_time := rise_time - WARNING_SECONDS
			var height := minf(surge_time / 0.25, (SURGE_SECONDS - surge_time) / 0.37)
			water_y = floor_y + lerpf(-0.21, 0.56, clampf(height, 0, 1))
	_runoff.position.y = water_y - 0.09
	_water_material.set_shader_parameter("surging", surge_phase in ["WARNING", "SURGE"])
	var feet := _feet()
	if surge_phase == "SURGE" and feet.x > _surge_start.position.x and feet.x < _surge_end.position.x and feet.y < water_y:
		_failure = "The sluice swept Rook away"
		_on_caught()


func _make_runoff() -> void:
	_runoff = MeshInstance3D.new()
	_runoff.name = "SluiceWater"
	var water := BoxMesh.new()
	water.size = Vector3(_surge_end.position.x - _surge_start.position.x, 0.18, 2.7)
	_runoff.mesh = water
	_water_material.shader = RUNOFF
	_runoff.material_override = _water_material
	_runoff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_runoff.position = (_surge_start.position + _surge_end.position) * 0.5 - Vector3(0, 0.30, 0.4)
	$EastQuay.add_child(_runoff)


func _on_caught() -> void:
	if caught or escaped:
		return
	if _failure.is_empty():
		_failure = "Rook missed the landing" if player.position.y < -3.0 else "The watch caught Rook"
	super._on_caught()


func _retry_checkpoint() -> void:
	if not caught:
		return
	retry_count += 1
	player.global_position = _checkpoint.global_position + Vector3.UP * 0.025
	player.reset_physics_interpolation()
	player.velocity = Vector3.ZERO
	player.facing = 1.0
	player.set_interaction_locked(false)
	_ferry.position = _west_berth.position
	_ferry.reset_physics_interpolation()
	_ferry_progress = 0.0
	ferry_state = "WEST"
	_capstan.rotation.z = 0.0
	_ferry_sound.stop()
	brake_set = false
	_update_brake()
	_surge_clock = 0.0
	_update_sluice(0.0)
	_sluice_lamp.collision_layer = 8
	_sluice_lamp.get_node("Bulb").show()
	_sluice_lamp.get_node("Light").show()
	var old_watch: Node = $Guards/EastWatch
	$Guards.remove_child(old_watch)
	old_watch.queue_free()
	var watch: LayeredStealthGuard = EAST_WATCH.instantiate()
	$Guards.add_child(watch)
	sensor.refresh_lights()
	watch.player_caught.connect(_on_caught)
	watch.navigation_ready = true
	watch._state_label.position.y = 1.23
	watch._state_label.pixel_size = 0.0057
	var contour := ShaderMaterial.new()
	contour.shader = HOUND_CONTOUR
	for mesh: MeshInstance3D in watch.get_node("VisualPivot").find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = contour
	$Guards/WarehouseWatch.active = true
	$Guards/PumpWatch.active = true
	_failure = ""
	_checkpoint_notice = 3.4
	var score: int = hud.score
	remove_child(hud)
	hud.queue_free()
	hud = HUD.new()
	hud.score = score
	add_child(hud)
	caught = false
