extends Node3D

signal lantern_picked_up

@export var page_width := 16.0
@export var pickup_radius := 1.35

@onready var player: CharacterBody3D = $Player
@onready var camera: Camera3D = $Camera3D
@onready var pages: Node3D = $Pages
@onready var lamp: Node3D = $Lamp
@onready var caption: Node3D = $Pages/Lantern/Caption
@onready var prompt: Label = $HUD/Prompt

var page_index := -1
var page_elapsed := 0.0
var picked_up := false
var previous_aspect: int


func _ready() -> void:
	previous_aspect = get_window().content_scale_aspect
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	camera.make_current()
	player.min_x = 0.7
	player.max_x = 62.7
	player.floor_snap_length = 0.45
	lantern_picked_up.connect($Pages/Lantern/Cues/Pickup.fire)
	_update_page()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		return
	_update_page()
	page_elapsed += delta
	var current_page := pages.get_child(page_index)
	for cue in current_page.get_node("Cues").get_children():
		cue.observe(player.global_position, page_width, page_elapsed)

	var in_reach := page_index == 2 and not picked_up and (
		player.global_position.distance_to(lamp.global_position) <= pickup_radius)
	prompt.text = ""
	if page_index == 0 and player.position.x < 2.0:
		prompt.text = "A / D OR STICK   ·   MOVE"
	elif in_reach:
		prompt.text = "E / CIRCLE   ·   PICK UP"
	elif page_index == 3 and $Pages/Exploration/Cues/Wait.fired:
		prompt.text = "R   ·   RESTART"

	if in_reach and Input.is_action_just_pressed("interact"):
		picked_up = true
		player.max_x = 62.7
		lamp.hide()
		lantern_picked_up.emit()

	if page_index == 2:
		caption.global_position = Vector3(clampf(player.position.x, 34.2, 45.8),
			player.position.y + 2.9, 0.15)


func _update_page() -> void:
	var next_page := clampi(floori(player.position.x / page_width), 0, pages.get_child_count() - 1)
	if next_page == page_index:
		return
	page_index = next_page
	page_elapsed = 0.0
	var page := pages.get_child(page_index) as Marker3D
	camera.position = page.position
	for index in pages.get_child_count():
		pages.get_child(index).visible = index == page_index


func _exit_tree() -> void:
	get_window().content_scale_aspect = previous_aspect
