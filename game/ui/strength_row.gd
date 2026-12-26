class_name StrengthRow
extends Panel
## A line on the settings screen with a bar from 0 to 100 percent. Drag it or tap anywhere on it.

signal changed(value: float)

const STEP := 0.05
const LEFT := 390.0
const RIGHT := 150.0
const THICK := 14.0

var value := 1.0:
	set(to):
		value = clampf(snappedf(to, STEP), 0.0, 1.0)
		if is_node_ready():
			_number.text = "%d%%" % roundi(value * 100.0)
		queue_redraw()

@onready var _number: Label = $Number


func _ready() -> void:
	value = value


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if (button != null and button.button_index == MOUSE_BUTTON_LEFT and button.pressed) or (motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var before := value
		value = inverse_lerp(LEFT, size.x - RIGHT, (event as InputEventMouse).position.x)
		if value != before:
			changed.emit(value)
		accept_event()


func _draw() -> void:
	var middle := size.y / 2.0
	var knob := Vector2(lerpf(LEFT, size.x - RIGHT, value), middle)
	draw_line(Vector2(LEFT, middle), Vector2(size.x - RIGHT, middle), Color(HitBurst.INK, 0.3), THICK, true)
	draw_line(Vector2(LEFT, middle), knob, HitBurst.CHILI, THICK, true)
	for end: Vector2 in [Vector2(LEFT, middle), Vector2(size.x - RIGHT, middle)]:
		draw_circle(end, THICK / 2.0, HitBurst.CHILI if end.x <= knob.x else Color(HitBurst.INK, 0.3), true, -1.0, true)
	draw_circle(knob, 22.0, HitBurst.CHILI, true, -1.0, true)
	draw_circle(knob, 13.0, HitBurst.CREAM, true, -1.0, true)
