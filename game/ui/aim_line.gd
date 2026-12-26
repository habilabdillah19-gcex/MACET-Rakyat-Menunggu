class_name AimLine
extends Control
## The planned flight, from the shoe in the hand to the place where it lands. Drawn over the street
## in screen space, so it stays readable at any distance, but as wide as something in the street
## would look: broad at the hand and fine at the car. The colour changes the moment letting go
## would hit the official's car, and the mark at the end closes: the sign to let go.

enum Look { RIBBON, DOTS, ARROWS }

const NAMES: Array[String] = ["Pita", "Titik", "Panah"]
const EARLY: Array[Color] = [Color(1.0, 0.96, 0.87), Color(1.0, 1.0, 1.0), Color(1.0, 0.5, 0.13)]
const LET_GO: Array[Color] = [Color(1.0, 0.74, 0.05), Color(0.05, 0.9, 0.8), Color(0.8, 1.0, 0.18)]
const SHADE := Color(0.1, 0.05, 0.08)
const METRES_WIDE := 0.085
const NARROWEST := 5.0
const WIDEST := 26.0
## Share of the line over which it appears at the hand.
const APPEARS := 0.16
## The shadow on the road starts here, beyond our own motorbike.
const SHADOW_FROM := 0.55
## Distance between two dots or two arrows, in widths of the line.
const DOT_STEP := 2.1
const ARROW_STEP := 2.7
const STEPS_PER_SECOND := 2.4
## Seconds the mark takes to close or to open.
const CLOSE_SECONDS := 0.12

var look := Look.RIBBON

var _path := PackedVector2Array()
var _widths := PackedFloat32Array()
var _ground := PackedVector2Array()
## The landing place and one metre to the right of it and up from it, or away over the road.
var _end := Vector2.ZERO
var _right := Vector2.ZERO
var _up := Vector2.ZERO
var _hits := false
var _closed := 0.0
var _clock := 0.0


func color() -> Color:
	return LET_GO[look] if _hits else EARLY[look]


## The line as it is on the screen, from the hand to the landing place.
func points() -> PackedVector2Array:
	return _path


func clear() -> void:
	if not _path.is_empty():
		_path.clear()
		_closed = 0.0
		queue_redraw()


## up is the direction in which the thing that is hit stands: upright for the car, flat for the road.
func show_path(camera: StreetCamera, path: PackedVector3Array, up: Vector3, hits: bool, clock: float) -> void:
	_path.clear()
	_widths.clear()
	_ground.clear()
	for p in path:
		var at := camera.to_screen(p)
		_path.append(at)
		_widths.append(clampf(at.distance_to(camera.to_screen(p + camera.basis.x * METRES_WIDE)), NARROWEST, WIDEST))
		_ground.append(camera.to_screen(Vector3(p.x, 0.02, p.z)))
	_end = _path[-1]
	_right = camera.to_screen(path[-1] + Vector3.RIGHT) - _end
	_up = camera.to_screen(path[-1] + up) - _end
	_hits = hits
	_closed = move_toward(_closed, 1.0 if hits else 0.0, clampf(clock - _clock, 0.0, 0.1) / CLOSE_SECONDS)
	_clock = clock
	queue_redraw()


func _draw() -> void:
	if _path.size() < 2:
		return
	var strength := PackedFloat32Array()
	for i in _path.size():
		strength.append(smoothstep(0.0, APPEARS, i / (_path.size() - 1.0)))
	var shadow := PackedFloat32Array()
	for i in _path.size():
		shadow.append(smoothstep(SHADOW_FROM, 1.0, i / (_path.size() - 1.0)))
	_strip(_ground, 0.8, 6.0, Color(SHADE, 0.4), shadow)
	match look:
		Look.RIBBON: _draw_ribbon(strength)
		Look.DOTS: _draw_dots(strength)
		Look.ARROWS: _draw_arrows(strength)


func _draw_ribbon(strength: PackedFloat32Array) -> void:
	_strip(_path, 0.5, 7.0, Color(SHADE, 0.34), strength)
	_strip(_path, 0.42, 1.5, Color(color(), 0.9), strength)
	# Light that runs from the hand to the car.
	var beat := fmod(_clock * 1.3, 1.25)
	var light := PackedFloat32Array()
	for i in _path.size():
		light.append(strength[i] * exp(-pow((i / (_path.size() - 1.0) - beat) / 0.1, 2.0)))
	_strip(_path, 0.5, 9.0, Color(1.0, 1.0, 1.0, 0.75), light)
	# Four pieces of a ring, which join.
	var piece := lerpf(0.19, 0.5, _closed) * PI / 2.0
	for shade: bool in [true, false]:
		for i in 4:
			var middle := PI / 4.0 + i * PI / 2.0
			var arc := _circle(lerpf(0.5, 0.4, _closed), middle - piece, middle + piece, 12)
			draw_polyline(arc, Color(SHADE, 0.4) if shade else color(), 9.0 if shade else 5.0, true)
	_disc(0.09 + 0.05 * _closed)


func _draw_dots(strength: PackedFloat32Array) -> void:
	for mark in _marks(DOT_STEP):
		var alpha: float = strength[mark.index]
		draw_circle(mark.at + Vector2(0.0, mark.width * 0.12), mark.width * 0.62, Color(SHADE, 0.34 * alpha), true, -1.0, true)
		draw_circle(mark.at, mark.width * 0.5, Color(color(), alpha), true, -1.0, true)
	var wave := fmod(_clock * 1.6, 1.0)
	draw_polyline(_circle(0.3 + 0.35 * wave, 0.0, TAU, 32), Color(color(), (1.0 - wave) * lerpf(0.5, 1.0, _closed)), 4.0, true)
	draw_polyline(_circle(0.3, 0.0, TAU, 32), Color(SHADE, 0.4), 9.0, true)
	draw_polyline(_circle(0.3, 0.0, TAU, 32), color(), 5.0, true)
	_disc(0.24 * _closed)


func _draw_arrows(strength: PackedFloat32Array) -> void:
	for shade: bool in [true, false]:
		for mark in _marks(ARROW_STEP):
			var ahead: Vector2 = mark.ahead * mark.width
			var aside := ahead.orthogonal() * 0.85
			var arrow := PackedVector2Array([mark.at - ahead * 0.45 + aside, mark.at + ahead * 0.45, mark.at - ahead * 0.45 - aside])
			var alpha: float = strength[mark.index]
			draw_polyline(arrow, Color(SHADE, 0.36 * alpha) if shade else Color(color(), alpha), mark.width * 0.42 + (4.0 if shade else 0.0), true)
		# The corners of a frame, which closes around the place.
		var reach := lerpf(0.62, 0.42, _closed)
		for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
			var tip := corner * reach
			var frame := PackedVector2Array([_on_landing(tip - Vector2(corner.x * 0.2, 0.0)), _on_landing(tip), _on_landing(tip - Vector2(0.0, corner.y * 0.2))])
			draw_polyline(frame, Color(SHADE, 0.4) if shade else color(), 9.0 if shade else 5.0, true)
	_disc(0.08)


## A band along a line. width is in widths of the line, soft the pixels over which its edge fades.
func _strip(line: PackedVector2Array, width: float, soft: float, tint: Color, strength: PackedFloat32Array) -> void:
	var corners := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in line.size():
		var along := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var aside := along.normalized().orthogonal()
		var half := _widths[i] * width
		for offset: float in [-half - soft, -half, half, half + soft]:
			corners.append(line[i] + aside * offset)
			colors.append(Color(tint, tint.a * strength[i] if absf(offset) <= half else 0.0))
		if i > 0:
			for k in 3:
				var a := i * 4 + k
				indices.append_array([a - 4, a - 3, a, a - 3, a + 1, a])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, corners, colors)


## Places along the line that wander to the car, closer together where the line is finer.
func _marks(gap: float) -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	var due := fmod(_clock * STEPS_PER_SECOND, 1.0) * gap
	for i in _path.size() - 1:
		var from := _path[i]
		var ahead := _path[i + 1] - from
		var length := ahead.length() / _widths[i]
		while due < length:
			marks.append({"at": from + ahead * due / length, "ahead": ahead.normalized(), "width": _widths[i], "index": i})
			due += gap
		due -= length
	return marks


## A place on the landing plane, in metres from its middle.
func _on_landing(metres: Vector2) -> Vector2:
	return _end + _right * metres.x + _up * metres.y


func _circle(metres: float, from: float, to: float, steps: int) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in steps + 1:
		line.append(_on_landing(Vector2.from_angle(lerpf(from, to, i / float(steps))) * metres))
	return line


func _disc(metres: float) -> void:
	var line := _circle(metres, 0.0, TAU, 20)
	line.remove_at(20)
	if absf(_right.cross(_up)) * metres * metres > 2.0:
		draw_colored_polygon(line, color())
