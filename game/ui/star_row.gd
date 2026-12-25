class_name StarRow
extends Control
## Three stars, of which some are earned. Drawn by hand because the fonts have no star.

const COUNT := 3
const GOLD := HitBurst.MARIGOLD
const EMPTY := Color(1.0, 0.95, 0.84, 0.28)

@export var earned := 0:
	set(value):
		earned = value
		queue_redraw()


func _draw() -> void:
	var radius := size.y / 2.0
	for i in COUNT:
		var centre := Vector2(size.x / 2.0 + (i - 1) * radius * 2.3, radius)
		var points := PackedVector2Array()
		for k in 10:
			points.append(centre + Vector2.from_angle(TAU * k / 10.0 - PI / 2.0) * radius * (1.0 if k % 2 == 0 else 0.45))
		draw_colored_polygon(points, GOLD if i < earned else EMPTY)
