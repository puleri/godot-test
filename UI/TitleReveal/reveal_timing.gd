extends Node
## Shared start delay and replay behavior for artwork and text reveals.

signal reveal_finished

@export_range(0.0, 30.0, 0.01, "or_greater", "suffix:s") var start_delay := 0.6
@export var play_on_ready := true

@onready var delay: Timer = $Delay


func _ready() -> void:
	_reset_visual()
	delay.timeout.connect(_play_reveal)
	if play_on_ready:
		reveal()


func reveal() -> void:
	delay.stop()
	_reset_visual()
	if start_delay > 0.0:
		delay.start(start_delay)
	else:
		_play_reveal()


func _reset_visual() -> void:
	pass


func _play_reveal() -> void:
	pass
