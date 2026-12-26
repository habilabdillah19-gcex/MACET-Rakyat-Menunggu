class_name HornIcon
extends Control
## An old hand horn: a rubber bulb, a bent tube and a wide bell, with its sound. Not a loudspeaker,
## which would look like a volume switch. Drawn by hand, so it stays sharp at any size.

const TILT := -0.32

@export var color := HitBurst.INK


func _draw() -> void:
	var unit := minf(size.x, size.y) / 100.0
	draw_set_transform(size / 2.0, TILT, Vector2.ONE * unit)
	draw_circle(Vector2(-36, 4), 15.0, color, true, -1.0, true)
	draw_line(Vector2(-22, 4), Vector2(-14, 4), color, 14.0, true)
	# The tube flares into the bell, along a curve above and the same below.
	var bell := PackedVector2Array()
	for i in 13:
		var share := i / 12.0
		bell.append(Vector2(lerpf(-14.0, 24.0, share), 4.0 - lerpf(4.5, 27.0, pow(share, 2.4))))
	for i in range(12, -1, -1):
		bell.append(Vector2(bell[i].x, 8.0 - bell[i].y))
	draw_colored_polygon(bell, color)
	draw_polyline(bell, color, 2.0, true)
	draw_line(Vector2(25, -25), Vector2(25, 33), color, 7.0, true)
	for end: float in [-25.0, 33.0]:
		draw_circle(Vector2(25, end), 3.5, color, true, -1.0, true)
	for angle: float in [-0.62, 0.0, 0.62]:
		var ray := Vector2.from_angle(angle)
		draw_line(Vector2(20, 4) + ray * 17.0, Vector2(20, 4) + ray * 32.0, color, 6.0, true)
