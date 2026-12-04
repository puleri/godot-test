extends "res://scripts/exchange_guard.gd"
## Keep the watch's light, posture and alert feedback without its debug label.


func _ready() -> void:
	super._ready()
	_state_label.hide()
