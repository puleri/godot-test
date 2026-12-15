extends Marker3D
## Place this marker in a page, then assign the lettering to reveal.

enum Trigger { CROSS_MARKER, NEAR_MARKER, PAGE_WIDTH_FRACTION, PAGE_TIME, EVENT }

@export var trigger := Trigger.CROSS_MARKER
@export var lettering: Node
@export_range(0.0, 30.0, 0.05, "or_greater", "suffix:m") var proximity := 2.0
@export_range(0.0, 1.0, 0.01) var page_width_fraction := 0.75
@export_range(0.0, 60.0, 0.1, "or_greater", "suffix:s") var seconds_on_page := 8.0
var fired := false


func observe(player_position: Vector3, page_width: float, elapsed: float) -> void:
	if fired:
		return
	match trigger:
		Trigger.CROSS_MARKER:
			if player_position.x >= global_position.x:
				fire()
		Trigger.NEAR_MARKER:
			if player_position.distance_to(global_position) <= proximity:
				fire()
		Trigger.PAGE_WIDTH_FRACTION:
			if absf(player_position.x - global_position.x) <= page_width * page_width_fraction:
				fire()
		Trigger.PAGE_TIME:
			if elapsed >= seconds_on_page:
				fire()


func fire() -> void:
	if fired or not is_instance_valid(lettering):
		return
	fired = true
	lettering.reveal()
