class_name SafeArea
extends Control
## Keeps its children clear of the camera hole and the navigation bar.


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	if not OS.has_feature("mobile"):
		return
	var window := Rect2(Vector2.ZERO, DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area()).intersection(window)
	if not safe.has_area():
		return
	var pixel := get_viewport_rect().size / window.size
	offset_left = safe.position.x * pixel.x
	offset_top = safe.position.y * pixel.y
	offset_right = (safe.end.x - window.end.x) * pixel.x
	offset_bottom = (safe.end.y - window.end.y) * pixel.y
