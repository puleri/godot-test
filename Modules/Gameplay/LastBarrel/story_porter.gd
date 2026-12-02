extends Node3D

@onready var driver = $AnimationDriver
@onready var last_position := global_position
var _turn_driver: RefCounted


func _ready() -> void:
	if name == "TeaWatch":
		var rig := $VisualPivot.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		_turn_driver = preload("res://Modules/Gameplay/LastBarrel/guard_turn_driver.gd").new($VisualPivot, rig, false)



func _physics_process(delta: float) -> void:
	var travel := global_position - last_position
	last_position = global_position
	driver.set_resolved_motion(Vector2(travel.x, travel.z).length() / delta, false, delta)
	if _turn_driver:
		_turn_driver.advance(delta)
	elif travel.length_squared() > 0.00003:
		$VisualPivot.rotation.y = atan2(-travel.z, travel.x)


func walk_to(at: Vector3, delta: float, speed: float) -> bool:
	if _turn_driver:
		face(at, delta)
	global_position = global_position.move_toward(at, speed * delta)
	return global_position.is_equal_approx(at)


func face(at: Vector3, delta: float) -> void:
	var direction := at - global_position
	if Vector2(direction.x, direction.z).length_squared() > 0.00003:
		var yaw := atan2(-direction.z, direction.x)
		if _turn_driver:
			_turn_driver.request(yaw)
		else:
			$VisualPivot.rotation.y = rotate_toward($VisualPivot.rotation.y, yaw, 7.0 * delta)
