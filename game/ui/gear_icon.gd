class_name GearIcon
extends Control
## The settings symbol. Drawn by hand, so it stays sharp at any size.

const TEETH := 8

@export var color := HitBurst.CREAM


func _draw() -> void:
	var centre := size / 2.0
	var radius := minf(size.x, size.y) / 2.0
	var rim := PackedVector2Array()
	for i in TEETH:
		# Out, along the tip, back in, along the gap.
		for corner: Vector2 in [Vector2(-0.27, 0.76), Vector2(-0.17, 1.0), Vector2(0.17, 1.0), Vector2(0.27, 0.76)]:
			rim.append(Vector2.from_angle(TAU * (i + corner.x) / TEETH) * radius * corner.y)
	for shadow: bool in [true, false]:
		var at := centre + (Vector2(0.0, 4.0) if shadow else Vector2.ZERO)
		var tint := Color(HitBurst.INK, 0.45) if shadow else color
		for i in rim.size():
			# In slices from the hole outwards, so the hole stays open.
			var from := rim[i]
			var to := rim[(i + 1) % rim.size()]
			draw_colored_polygon([at + from, at + to, at + to.normalized() * radius * 0.36, at + from.normalized() * radius * 0.36], tint)
