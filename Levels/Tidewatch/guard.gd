extends LayeredStealthGuard

var watch_remaining := 0.0
var _watch_source := Vector3.ZERO
var _fog_visibility := 1.0
var _fog_meshes: Array[GeometryInstance3D] = []


func _ready() -> void:
	super._ready()
	for mesh: GeometryInstance3D in $VisualPivot.find_children("*", "GeometryInstance3D", true, false):
		_fog_meshes.append(mesh)


func show_through_haze(amount: float) -> void:
	if not is_equal_approx(_fog_visibility, amount):
		_fog_visibility = amount
		visible = amount > 0.0
		for mesh in _fog_meshes:
			mesh.transparency = 1.0 - amount
		set_suspicion_visible(amount > 0.9)
	# The awareness controller sets a fresh label color during physics.
	_state_label.modulate.a = amount


func can_see_player() -> bool:
	if is_instance_valid(_player) and _player.concealed:
		recognition_strength = 0.0
		visible_exposure = 0.0
		uncertain_visible = false
		return false
	return super.can_see_player()


func hold_watch(at: Vector3) -> void:
	if guard_state not in [GuardState.PATROL, GuardState.RETURN]:
		return
	_watch_source = at
	watch_remaining = 3.0
	_suspicion_bubble.show_audio_alert()


func _physics_process(delta: float) -> void:
	watch_remaining = maxf(0.0, watch_remaining - delta)
	super._physics_process(delta)
	# Sight and pursuit take priority over holding the patrol lane.
	if guard_state not in [GuardState.PATROL, GuardState.RETURN]:
		watch_remaining = 0.0


func can_reach_sound(at: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(_agent.get_navigation_map(), global_position, at, true)
	return not path.is_empty() and path[-1].distance_to(at) < 0.8


func _update_route(delta: float) -> void:
	if watch_remaining > 0.0:
		_face_watch_source(delta)
	else:
		super._update_route(delta)


func _return_to_patrol(delta: float) -> void:
	if watch_remaining > 0.0:
		_face_watch_source(delta)
	else:
		super._return_to_patrol(delta)


func _face_watch_source(delta: float) -> void:
	_stop_horizontal(delta)
	_face_position(_watch_source, delta)
