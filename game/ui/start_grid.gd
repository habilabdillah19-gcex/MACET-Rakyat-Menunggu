class_name StartGrid
extends Control
## The place in the queue, shown like the starting grid of a motorcycle race: the view glides from
## the stop line back to the player's own slot, and is gone two seconds later.

const SECONDS := 2.3
const FADE_SECONDS := 0.3
const GLIDE_SECONDS := 1.15
const LANES := 3
## Our own slot is in the middle of its row.
const OWN_LANE := 1
## How much every next place in a row stands further back, in rows.
const STAGGER := 0.2
## Rows are drawn while they are this far ahead of or behind the middle of the view.
const AHEAD := 5.0
const BEHIND := 1.35
const SHRINK := 0.3
const LANE_WIDTH := 225.0
const BIKES: Array[Color] = [Color8(38, 38, 44), Color8(226, 226, 222), Color8(28, 78, 150), Color8(120, 122, 128), Color8(20, 110, 74)]
const HELMETS: Array[Color] = [Color8(240, 240, 236), Color8(24, 120, 60), Color8(30, 30, 34), Color8(0, 158, 150), Color8(214, 120, 30)]

## "P29", and the words below it.
var place := ""
var note := ""

var _row := 1
var _age := SECONDS
var _still := false


func _ready() -> void:
	hide()


func play(row: int, words: String) -> void:
	_row = row
	place = "P%d" % ((row - 1) * LANES + OWN_LANE + 1)
	note = words
	_age = 0.0
	modulate.a = 1.0
	show()
	queue_redraw()


## Fades at once, because there is something else to look at.
func dismiss() -> void:
	_age = maxf(_age, SECONDS - FADE_SECONDS)


func tick(dt: float, reduced_motion: bool) -> void:
	if not visible:
		return
	_still = reduced_motion
	_age += dt
	if _age >= SECONDS:
		hide()
		return
	modulate.a = clampf(minf((SECONDS - _age) / FADE_SECONDS, 1.0 if _still else _age / 0.12), 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	# The street behind steps back for a moment.
	draw_rect(Rect2(-2000.0, -2000.0, 5000.0, 6000.0), Color(HitBurst.INK, 0.62))
	var glide := 1.0 if _still else ease(clampf(_age / GLIDE_SECONDS, 0.0, 1.0), -2.2)
	var focus := lerpf(0.4, _row, glide)
	_draw_road(focus)
	for row in range(maxi(1, ceili(focus - AHEAD)), mini(LevelDefinition.GRID_ROWS, floori(focus + BEHIND)) + 1):
		for lane in LANES:
			_draw_slot(row, lane, focus)
	draw_set_transform(Vector2.ZERO)
	_draw_words(glide)


## Where a place on the road is seen, and how large: x and y in pixels, z the scale.
func _seen(across: float, row: float, focus: float) -> Vector3:
	var near := 1.0 / (1.0 + SHRINK * (focus - row))
	return Vector3(size.x / 2.0 + across * LANE_WIDTH * near, lerpf(size.y * 0.16, size.y * 0.72, near), near)


func _strength(row: float, focus: float) -> float:
	return clampf((AHEAD - (focus - row)) / 1.6, 0.0, 1.0) * clampf((BEHIND + focus - row) / 0.5, 0.0, 1.0)


func _draw_road(focus: float) -> void:
	for side: float in [-1.72, 1.72]:
		var from := _seen(side, focus - AHEAD + 0.4, focus)
		var to := _seen(side, focus + BEHIND, focus)
		var ink := Color(HitBurst.CREAM, 0.75)
		draw_polygon([Vector2(from.x - 3.0, from.y), Vector2(from.x + 3.0, from.y), Vector2(to.x + 9.0, to.y), Vector2(to.x - 9.0, to.y)],
			[Color(ink, 0.0), Color(ink, 0.0), ink, ink])
	# The stop line, chequered as at a race.
	if _strength(0.2, focus) <= 0.0:
		return
	for line in 2:
		for i in 16:
			var left := lerpf(-1.7, 1.7, i / 16.0)
			var right := lerpf(-1.7, 1.7, (i + 1) / 16.0)
			var corners := PackedVector2Array()
			for corner: Vector2 in [Vector2(left, 0.1), Vector2(right, 0.1), Vector2(right, 0.24), Vector2(left, 0.24)]:
				var at := _seen(corner.x, corner.y + line * 0.14, focus)
				corners.append(Vector2(at.x, at.y))
			draw_colored_polygon(corners, Color(HitBurst.CREAM if (i + line) % 2 == 0 else HitBurst.INK, _strength(0.2, focus)))


func _draw_slot(row: int, lane: int, focus: float) -> void:
	var own := row == _row and lane == OWN_LANE
	var depth := row + (lane - 1) * STAGGER
	var at := _seen(lane - 1.0, depth, focus)
	var strength := _strength(depth, focus)
	var shape := Vector2(at.z, at.z * 0.86)
	draw_set_transform(Vector2(at.x, at.y), 0.0, shape)
	var beat := 0.0 if _still else 0.5 + 0.5 * sin(_age * 9.0)
	var paint := HitBurst.MARIGOLD if own else HitBurst.CREAM
	if own:
		draw_circle(Vector2(0.0, 6.0), 118.0 + 10.0 * beat, Color(HitBurst.MARIGOLD, 0.22), true, -1.0, true)
	draw_polyline([Vector2(-62, -48), Vector2(-62, -84), Vector2(62, -84), Vector2(62, -48)], Color(paint, strength * (1.0 if own else 0.7)), 11.0 if own else 7.0, true)
	var pick := row * 7 + lane * 3
	_draw_bike(HitBurst.CHILI if own else BIKES[pick % BIKES.size()], HitBurst.MARIGOLD if own else HELMETS[(pick + row) % HELMETS.size()], strength if own else strength * 0.82)


## A scooter with its rider, seen from above and driving up.
func _draw_bike(paint: Color, helmet: Color, alpha: float) -> void:
	var dark := Color(0.07, 0.07, 0.08, alpha)
	_pill(Vector2(0, -66), Vector2(0, -44), 8.0, dark)
	_pill(Vector2(0, 52), Vector2(0, 78), 10.0, dark)
	_pill(Vector2(0, -40), Vector2(0, -28), 19.0, Color(paint, alpha))
	_pill(Vector2(0, -20), Vector2(0, 54), 16.0, Color(paint.darkened(0.12), alpha))
	draw_colored_polygon([Vector2(-6, 56), Vector2(6, 56), Vector2(9, 66), Vector2(-9, 66)], Color(0.95, 0.12, 0.08, alpha))
	_pill(Vector2(-37, -26), Vector2(37, -26), 4.5, dark)
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(side * 20, -28), Vector2(side * 32, -44), dark, 3.0, true)
		draw_circle(Vector2(side * 34, -46), 6.5, dark, true, -1.0, true)
		# Arms from the shoulders to the grips.
		draw_line(Vector2(side * 25, 10), Vector2(side * 33, -22), Color(paint.lerp(helmet, 0.35).darkened(0.35), alpha), 13.0, true)
	_pill(Vector2(-20, 14), Vector2(20, 14), 15.0, Color(paint.lerp(helmet, 0.35).darkened(0.25), alpha))
	draw_circle(Vector2(0, 4), 20.0, Color(helmet.darkened(0.3), alpha), true, -1.0, true)
	draw_circle(Vector2(0, 3), 17.0, Color(helmet, alpha), true, -1.0, true)
	draw_arc(Vector2(0, 3), 13.0, -2.5, -0.64, 12, Color(0.05, 0.05, 0.06, alpha), 6.0, true)


func _pill(from: Vector2, to: Vector2, radius: float, tint: Color) -> void:
	draw_line(from, to, tint, radius * 2.0, true)
	draw_circle(from, radius, tint, true, -1.0, true)
	draw_circle(to, radius, tint, true, -1.0, true)


func _draw_words(glide: float) -> void:
	var font := HitBurst.LETTERS
	var pop := 1.0 if _still else 1.0 + 0.35 * pow(1.0 - glide, 3.0)
	draw_set_transform(Vector2(size.x / 2.0, 70.0), 0.0, Vector2.ONE * pop)
	var start := Vector2(-450.0, 60.0)
	draw_string_outline(font, start, place, HORIZONTAL_ALIGNMENT_CENTER, 900.0, 170, 26, HitBurst.INK)
	draw_string(font, start, place, HORIZONTAL_ALIGNMENT_CENTER, 900.0, 170, HitBurst.MARIGOLD)
	draw_string_outline(font, start + Vector2(0.0, 72.0), note, HORIZONTAL_ALIGNMENT_CENTER, 900.0, 46, 14, HitBurst.INK)
	draw_string(font, start + Vector2(0.0, 72.0), note, HORIZONTAL_ALIGNMENT_CENTER, 900.0, 46, HitBurst.CREAM)
	draw_set_transform(Vector2.ZERO)
