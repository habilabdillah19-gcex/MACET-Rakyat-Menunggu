class_name SwitchRow
extends Button
## A line on the settings screen that is on or off.

const TRACK := Vector2(92.0, 52.0)
const MARGIN := 28.0

var _track := StyleBoxFlat.new()


func _ready() -> void:
	_track.set_corner_radius_all(26)
	toggled.connect(func(_on: bool) -> void: queue_redraw())


func _draw() -> void:
	var place := Vector2(size.x - TRACK.x - MARGIN, (size.y - TRACK.y) / 2.0)
	_track.bg_color = HitBurst.CHILI if button_pressed else Color(HitBurst.INK, 0.3)
	draw_style_box(_track, Rect2(place, TRACK))
	var knob := place + Vector2(TRACK.x - 26.0 if button_pressed else 26.0, 26.0)
	draw_circle(knob, 20.0, HitBurst.CREAM, true, -1.0, true)
