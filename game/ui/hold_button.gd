class_name HoldButton
extends Panel
## Reports finger down and up. Every finger counts on its own, so the horn works while the other
## thumb holds the throw, which Godot's own buttons do not allow. Sliding off still releases.

signal pressed
signal released
## The touch ended without the finger being lifted: the phone took it for a gesture of its own.
signal dropped

var _finger := -1


func _init() -> void:
	resized.connect(func() -> void: pivot_offset = size / 2.0)
	visibility_changed.connect(_let_go)


func _gui_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null:
		return
	if touch.pressed and _finger < 0:
		_finger = touch.index
		scale = Vector2.ONE * 0.95
		pressed.emit()
	elif not touch.pressed and touch.index == _finger:
		_let_go()
		if touch.canceled:
			dropped.emit()
		else:
			released.emit()


func _let_go() -> void:
	_finger = -1
	scale = Vector2.ONE
