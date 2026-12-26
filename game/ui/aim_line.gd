class_name AimLine
extends Control
## The planned flight, from the shoe in the hand to the place where it lands. Drawn over the street
## in screen space, so it stays readable at any distance, but as wide as something in the street
## would look: broad at the hand and fine at the car. The colour changes the moment letting go
## would hit the official's car, and the mark at the end closes: the sign to let go.

const EARLY := Color(1.0, 0.96, 0.87)
const LET_GO := Color(1.0, 0.74, 0.05)
const SHADE := Color(0.1, 0.05, 0.08)
const METRES_WIDE := 0.085
const NARROWEST := 5.0
const WIDEST := 26.0
## Share of the line over which it appears at the hand.
const APPEARS := 0.16
## The shadow on the road starts here, beyond our own motorbike.
const SHADOW_FROM := 0.55
## Seconds the mark takes to close or to open.
const CLOSE_SECONDS := 0.12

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
	return LET_GO if _hits else EARLY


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
