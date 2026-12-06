extends Node3D

@export var can_peek := true
var opened := false
var _panel: StaticBody3D


func _ready() -> void:
	_panel = $Panel


func open() -> void:
	if opened:
		return
	opened = true
	_panel.collision_layer = 0
	create_tween().tween_property(_panel, "position:y", 2.23, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
