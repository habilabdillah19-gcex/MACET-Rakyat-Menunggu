class_name AimLine
extends Control
## The planned flight as a dashed line with a ring at its end. Drawn over the street in screen
## space, so it stays readable at any distance. Red until letting go
## would hit the official's car, and green then: the sign to let go.

const ON_TARGET := Color(0.16, 0.85, 0.36)
const OFF_TARGET := Color(0.96, 0.13, 0.1)
const OUTLINE := Color(0.165, 0.063, 0.125, 0.6)
const METRES_WIDE := 0.07
const DASH := 26.0
const GAP := 16.0
const SCROLL := 70.0  # pixels per second

var _path := PackedVector2Array()
var _widths := PackedFloat32Array()
var _ring := PackedVector2Array()
var _color := OFF_TARGET
var _scroll := 0.0


func color() -> Color:
	return _color


func clear() -> void:
	if not _path.is_empty():
		_path.clear()
		queue_redraw()


func show_path(camera: StreetCamera, path: PackedVector3Array, ring: PackedVector3Array, hits: bool, clock: float) -> void:
	_path.clear()
	_widths.clear()
	_ring.clear()
	for p in path:
		var at := camera.to_screen(p)
		_path.append(at)
		_widths.append(clampf(at.distance_to(camera.to_screen(p + camera.basis.x * METRES_WIDE)), 5.0, 16.0))
	for p in ring:
		_ring.append(camera.to_screen(p))
	_color = ON_TARGET if hits else OFF_TARGET
	_scroll = fmod(clock * SCROLL, DASH + GAP)
	queue_redraw()


func _draw() -> void:
	if _path.is_empty():
		return
	var dashes := _dashes()
	for dash in dashes:
		draw_polyline(dash.points, OUTLINE, dash.width + 6.0, true)
	draw_polyline(_ring, OUTLINE, 12.0, true)
	for dash in dashes:
		draw_polyline(dash.points, _color, dash.width, true)
	draw_polyline(_ring, _color, 6.0, true)


## Cuts the path into dashes that wander from the hand to the target.
func _dashes() -> Array[Dictionary]:
	var dashes: Array[Dictionary] = []
	var phase := DASH + GAP - _scroll  # position inside the pattern
	var points := PackedVector2Array()
	for i in _path.size() - 1:
		var from := _path[i]
		var length := from.distance_to(_path[i + 1])
		var done := 0.0
		while done < length:
			var drawing := phase < DASH
			var part := minf((DASH if drawing else DASH + GAP) - phase, length - done)
			if drawing:
				if points.is_empty():
					points.append(from.lerp(_path[i + 1], done / length))
				points.append(from.lerp(_path[i + 1], (done + part) / length))
			done += part
			phase += part
			if drawing and phase >= DASH - 0.001:
				dashes.append({"points": points, "width": _widths[i]})
				points = PackedVector2Array()
			if phase >= DASH + GAP - 0.001:
				phase = 0.0
	if points.size() > 1:
		dashes.append({"points": points, "width": _widths[-1]})
	return dashes
