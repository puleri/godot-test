extends Node3D

const Cutaway := preload("res://Modules/Gameplay/LastBarrel/dock_cutaway.gd")
@onready var animation: AnimationPlayer = $AnimationPlayer
var _turn_driver: RefCounted


func _ready() -> void:
	$Speech.layers = Cutaway.FEEDBACK_MASK
	animation.play("Idle")
	if name == "Shipmaster":
		var rig := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		_turn_driver = preload("res://Modules/Gameplay/LastBarrel/guard_turn_driver.gd").new(self, rig, true)


func walk_to(at: Vector3, delta: float, speed: float) -> bool:
	var distance := global_position.distance_to(at)
	if distance <= speed * delta:
		global_position = at
		animation.play("Idle", 0.12)
		return true
	if _turn_driver:
		face(at, delta)
	else:
		look_at(Vector3(at.x, global_position.y, at.z))
	global_position = global_position.move_toward(at, speed * delta)
	if animation.current_animation != "Walk":
		animation.play("Walk", 0.12)
	return false


func says(line: String) -> void:
	$Speech.text = line


func face(at: Vector3, delta: float) -> void:
	var direction := at - global_position
	if Vector2(direction.x, direction.z).length_squared() > 0.00003:
		var yaw := atan2(-direction.x, -direction.z)
		if _turn_driver:
			_turn_driver.request(yaw)
		else:
			rotation.y = rotate_toward(rotation.y, yaw, 5.0 * delta)


func _physics_process(delta: float) -> void:
	if _turn_driver:
		_turn_driver.advance(delta)
