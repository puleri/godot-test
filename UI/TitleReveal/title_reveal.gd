extends "res://UI/TitleReveal/reveal_timing.gd"
## Plays a non-looping artwork sequence and holds its final frame.


@onready var artwork: AnimatedSprite2D = get_node(".") as AnimatedSprite2D


func _ready() -> void:
	artwork.animation_finished.connect(func() -> void: reveal_finished.emit())
	super._ready()


func _reset_visual() -> void:
	artwork.stop()
	artwork.set_frame_and_progress(0, 0.0)
	artwork.hide()


func _play_reveal() -> void:
	artwork.show()
	artwork.play(&"reveal")
