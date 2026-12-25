class_name HitBurst
extends Control
## The party when a shoe lands: turning rays, letters that pop in one by one, confetti, and a badge
## with points and combo. Reduced motion keeps the words and drops the movement.

const SECONDS := 1.6
const FADE_SECONDS := 0.25
const LETTER_DELAY := 0.05
const LETTER_POP := 0.22
const RAYS := 16
const RAY_LENGTH := 450.0
const CONFETTI := 48
const INK := Color8(42, 16, 32)
const CREAM := Color8(255, 243, 214)
const CHILI := Color8(232, 53, 43)
const MARIGOLD := Color8(255, 194, 26)
const PARTY: Array[Color] = [CHILI, MARIGOLD, Color8(0, 158, 150), CREAM, Color8(236, 64, 140)]
const LETTERS := preload("res://fonts/Bungee-Regular.ttf")

var _title := ""
var _badge := ""
## Off when there is something to see behind the words.
var _rays := true
var _age := SECONDS
var _still := false
var _throw: Array[Vector2] = []
var _pieces: Array[Vector2] = []
var _plate := StyleBoxFlat.new()


func _ready() -> void:
	_plate.bg_color = CHILI
	_plate.set_corner_radius_all(42)
	hide()


func play(title: String, badge: String, rays := true) -> void:
	_title = title
	_badge = badge
	_rays = rays
	_age = 0.0
	_throw.clear()
	_pieces.clear()
	for i in CONFETTI:
		var push := Vector2.from_angle(TAU * (i + randf()) / CONFETTI) * randf_range(500.0, 1400.0)
		_throw.append(push + Vector2(0.0, -420.0))
		_pieces.append(Vector2(randf_range(14.0, 26.0), randf_range(24.0, 38.0)))
	show()
	queue_redraw()


func stop() -> void:
	_age = SECONDS
	hide()


func tick(dt: float, reduced_motion: bool) -> void:
	if not visible:
		return
	_still = reduced_motion
	_age += dt
	if _age >= SECONDS:
		stop()
		return
	modulate.a = clampf((SECONDS - _age) / FADE_SECONDS, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var centre := size / 2.0
	if not _still and _rays:
		var flash := 0.55 * clampf(1.0 - _age / 0.16, 0.0, 1.0)
		draw_rect(Rect2(-2000.0, -2000.0, 5000.0, 6000.0), Color(1.0, 0.95, 0.8, flash))
	if _rays:
		_draw_rays(centre)
	if not _still:
		_draw_confetti(centre)
	_draw_letters(centre)
	_draw_badge(centre + Vector2(0.0, 138.0))
	draw_set_transform(Vector2.ZERO)


func _draw_rays(centre: Vector2) -> void:
	draw_set_transform(centre, 0.0 if _still else deg_to_rad(_age * 40.0), Vector2.ONE * _pop(_age / 0.25))
	var near := Color(MARIGOLD, 0.85)
	var far := Color(MARIGOLD, 0.0)
	for i in RAYS:
		var angle := TAU * i / RAYS
		var left := Vector2.from_angle(angle)
		var right := Vector2.from_angle(angle + PI / RAYS)
		draw_colored_polygon([Vector2.ZERO, left * RAY_LENGTH * 0.55, right * RAY_LENGTH * 0.55], near)
		draw_polygon([left * RAY_LENGTH * 0.55, left * RAY_LENGTH, right * RAY_LENGTH, right * RAY_LENGTH * 0.55],
			[near, far, far, near])


func _draw_confetti(centre: Vector2) -> void:
	var drag := (1.0 - exp(-2.2 * _age)) / 2.2
	for i in CONFETTI:
		var place := centre + _throw[i] * drag + Vector2(0.0, 620.0 * _age * _age)
		var turn := deg_to_rad(i * 47.0 + _age * (420.0 if i % 2 == 0 else -360.0))
		var flip := cos(_age * 9.0 + i)
		draw_set_transform(place, turn, Vector2(flip if absf(flip) > 0.05 else 0.05, 1.0))
		draw_rect(Rect2(-_pieces[i] / 2.0, _pieces[i]), PARTY[i % PARTY.size()])


func _draw_letters(centre: Vector2) -> void:
	var font_size := 122 if _title.length() > 4 else 190
	for i in _title.length():
		var side := 1.0 if i % 2 == 0 else -1.0
		var tilt := -7.0 * side - (0.0 if _still else 4.0 * sin(_age * 14.0 + i))
		var offset := Vector2((i - (_title.length() - 1) / 2.0) * font_size * 0.78, -8.0 * side)
		draw_set_transform(centre + offset, deg_to_rad(tilt), Vector2.ONE * _pop((_age - i * LETTER_DELAY) / LETTER_POP))
		var width := LETTERS.get_string_size(_title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var start := Vector2(-width / 2.0, font_size * 0.36)
		draw_string_outline(LETTERS, start, _title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 34, INK)
		draw_string_outline(LETTERS, start, _title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 18, CREAM)
		draw_string(LETTERS, start, _title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, MARIGOLD if i % 2 == 0 else CHILI)


func _draw_badge(centre: Vector2) -> void:
	draw_set_transform(centre, 0.0, Vector2.ONE * _pop((_age - 0.22) / LETTER_POP))
	draw_style_box(_plate, Rect2(-230.0, -42.0, 460.0, 84.0))
	draw_string(LETTERS, Vector2(-220.0, 14.0), _badge, HORIZONTAL_ALIGNMENT_CENTER, 440.0, 38, CREAM)


## 0 to 1 with an overshoot of about a quarter.
func _pop(t: float) -> float:
	if _still:
		return 1.0
	t = clampf(t, 0.0, 1.0) - 1.0
	return maxf(0.001, 1.0 + 2.7 * t * t * t + 1.7 * t * t)
