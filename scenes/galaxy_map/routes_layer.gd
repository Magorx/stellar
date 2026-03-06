extends Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var galaxy_map: GalaxyMap = get_parent()
	if galaxy_map and galaxy_map.has_method("draw_routes"):
		galaxy_map.draw_routes(self)
