extends SceneTree
## Writes textures/Grade.png, the colour grade: a cube that gives every colour on the screen its film colour.
## The slices of the cube, one per blue, lie side by side and are imported as a 3D texture.
##   godot --headless --path game --script res://tools/build_grade.gd

const SIZE := 32
const FILE := "res://textures/Grade.png"
const SHADOWS := Vector3(0.004, 0.012, 0.022)
const LIGHTS := Vector3(1.012, 1.0, 0.975)


func _initialize() -> void:
	quit()  # after this frame, also when something below fails
	var sheet := Image.create(SIZE * SIZE, SIZE, false, Image.FORMAT_RGB8)
	for b in SIZE:
		for g in SIZE:
			for r in SIZE:
				sheet.set_pixel(b * SIZE + r, g, graded(Color(r, g, b) / (SIZE - 1.0)))
	assert(sheet.save_png(FILE) == OK)
	print("grade written")


## A little blue in the shadows, a little warmth in the lights, deep but never empty blacks, and leaves that lean to olive.
static func graded(color: Color) -> Color:
	var c := Vector3(color.r, color.g, color.b)
	var light := c.dot(Vector3(0.2126, 0.7152, 0.0722))
	# Greens are yellower and calmer on film.
	var green := clampf(c.y - maxf(c.x, c.z), 0.0, 1.0)
	c = c.lerp(Vector3(maxf(c.x, c.y * 0.90), c.y * 0.92, c.z * 0.80), clampf(green * 1.6, 0.0, 0.55))
	# Contrast: a soft S around the middle, on every channel, which also deepens the colours.
	c = Vector3(_curve(c.x), _curve(c.y), _curve(c.z))
	var dark := pow(1.0 - light, 3.0)
	c += SHADOWS * dark
	c = c * Vector3.ONE.lerp(LIGHTS, smoothstep(0.2, 0.9, light))
	return Color(clampf(c.x, 0.0, 1.0), clampf(c.y, 0.0, 1.0), clampf(c.z, 0.0, 1.0))


static func _curve(v: float) -> float:
	return lerpf(v, smoothstep(0.0, 1.0, v), 0.42)
