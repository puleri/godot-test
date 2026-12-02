extends RefCounted
## Waypoints keep the watch on walkable boards and give each turn a visible pause.

const OFFICE := preload("res://Modules/Gameplay/LastBarrel/office_layout.gd")
const ENTRY_POST := Vector3(-7.64, 0, 1.87)
const FRONT_DOOR := Vector3(-6.10, 0, 4.35)
const TEA_ROUTE := [
	[Vector3(-9.28, 0, 1.87), Vector3(-11.10, 0, 1.87), 0.0, "ON ROUNDS"],
	[Vector3(-10.95, 0, 0.47), Vector3(-11.80, 0, -2.65), 0.0, "ON ROUNDS"],
	[Vector3(-10.95, 0, -2.65), Vector3(-10.05, 0, -5.75), 4.1, "CHECKING THE KITCHEN"],
	[Vector3(-10.95, 0, 0.47), Vector3(-8.0, 0, 1.87), 0.0, "ON ROUNDS"],
	[Vector3(-9.28, 0, 1.87), FRONT_DOOR, 0.0, "ON ROUNDS"],
	[ENTRY_POST, FRONT_DOOR, 2.8, "WATCHING THE DOOR"],
]
const LANDING_ROUTE := [
	[Vector3(-11.25, 2.8, 3.58), Vector3(-11.38, 2.8, 0.7), 4.4, "AT THE WINDOW"],
	[Vector3(-8.07, 2.8, 3.58), Vector3(-6.5, 2.8, 0.9), 2.6, "WATCHING THE STAIRS"],
]

var actor: Node3D
var route: Array
var range_limit: float
var awareness := 0.0
var sees_player := false
var _destination := 0
var _pause := 0.0
var _investigate_time := 0.0
var _investigate_at := Vector3.ZERO
var _distraction_time := 0.0


func _init(guard: Node3D, steps: Array, sight_range: float) -> void:
	actor = guard
	route = steps
	range_limit = sight_range


func advance(delta: float) -> void:
	if _distraction_time > 0.0:
		_distraction_time -= delta
		actor.face(_investigate_at, delta)
		return
	if _investigate_time > 0.0:
		_investigate_time -= delta
		actor.face(_investigate_at, delta)
		return
	if _pause > 0.0:
		_pause -= delta
		actor.face(route[posmod(_destination - 1, route.size())][1], delta)
		return
	if actor.walk_to(route[_destination][0], delta, 1.42):
		_pause = route[_destination][2]
		_destination = (_destination + 1) % route.size()


func observe(at: Vector3, speed: float, concealed: bool, delta: float, ray_clear: Callable) -> void:
	sees_player = false
	var offset := at - actor.global_position
	var distance := Vector2(offset.x, offset.z).length()
	if not concealed and not distracted() and distance < range_limit and OFFICE.same_watch_level(actor.global_position, at):
		var forward: Vector3 = actor.get_node("VisualPivot").global_basis.x
		if actor._turn_driver:
			forward = forward.rotated(Vector3.UP, actor._turn_driver.gaze_offset())
		var in_view := distance < 0.83 or forward.dot(Vector3(offset.x, 0, offset.z).normalized()) > 0.78
		sees_player = in_view and ray_clear.call(actor.global_position + Vector3.UP * 0.95, at + Vector3.UP * 0.32)
	if sees_player:
		var gain := lerpf(0.62, 1.0, 1.0 - smoothstep(0.75, 3.5, distance))
		awareness = minf(1.0, awareness + delta * gain * (0.78 if speed < 2.2 else 1.0))
		actor.face(at, delta)
	else:
		awareness = maxf(0.0, awareness - delta * 0.9)


func listen(at: Vector3, radius: float, ray_clear: Callable) -> bool:
	var ear := actor.global_position + Vector3.UP * 0.95
	if distracted() or actor.global_position.distance_to(at) > radius or not OFFICE.same_watch_level(actor.global_position, at):
		return false
	if not ray_clear.call(ear, at + Vector3.UP * 0.32):
		return false
	_investigate_at = at
	_investigate_time = 1.65
	awareness = maxf(awareness, 0.28)
	return true


func distract(at: Vector3) -> void:
	_distraction_time = 4.0
	_investigate_time = 0.0
	_investigate_at = at
	sees_player = false


func distracted() -> bool:
	return _distraction_time > 0.0


func activity() -> String:
	if sees_player:
		return "SUSPICIOUS"
	if distracted():
		return "DISTRACTED"
	if _investigate_time > 0.0:
		return "LISTENING"
	if _pause > 0.0:
		return route[posmod(_destination - 1, route.size())][3]
	return "ON ROUNDS"
