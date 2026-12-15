extends Node2D

const PAGE_SIZE := Vector2(1632, 918)


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_page)
	_fit_page()


func _fit_page() -> void:
	var viewport_size := get_viewport_rect().size
	var factor := minf(viewport_size.x / PAGE_SIZE.x, viewport_size.y / PAGE_SIZE.y)
	$Page.scale = Vector2.ONE * factor
	$Page.position = (viewport_size - PAGE_SIZE * factor) * 0.5
