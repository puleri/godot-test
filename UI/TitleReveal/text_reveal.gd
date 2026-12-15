extends "res://UI/TitleReveal/reveal_timing.gd"
## A short, stepped entrance that keeps the lettering at full ink strength.

@onready var lettering: Label3D = get_node(".") as Label3D
@onready var resting_scale: Vector3 = lettering.scale
var entrance: Tween


func _reset_visual() -> void:
	if entrance:
		entrance.kill()
	lettering.hide()
	lettering.scale = resting_scale


func _play_reveal() -> void:
	lettering.scale = resting_scale * Vector3(0.94, 0.67, 1.0)
	lettering.show()
	entrance = create_tween()
	entrance.tween_interval(0.06)
	entrance.tween_callback(func() -> void:
		lettering.scale = resting_scale * Vector3(1.02, 1.08, 1.0))
	entrance.tween_interval(0.07)
	entrance.tween_callback(func() -> void:
		lettering.scale = resting_scale
		reveal_finished.emit())
