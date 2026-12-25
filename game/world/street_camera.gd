class_name StreetCamera
extends Camera3D
## A lens given as the vertical angle on a 9:16 screen. Phones taller than that keep the full street
## width and gain sky, instead of losing the sides.

const SHAPE := 9.0 / 16.0

@export_range(20.0, 100.0, 0.1, "degrees") var lens := 58.0:
	set(value):
		lens = value
		_fit()


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


## Where a point of the street appears on the screen. Camera3D.unproject_position does not know
## about a frustum that keeps its width.
func to_screen(point: Vector3) -> Vector2:
	var screen := get_viewport().get_visible_rect().size
	var seen := global_transform.affine_inverse() * point
	var on_lens := Vector2(seen.x, seen.y) * near / -seen.z - frustum_offset
	var width := size if keep_aspect == KEEP_WIDTH else size * screen.x / screen.y
	return screen / 2.0 + Vector2(on_lens.x, -on_lens.y) * screen.x / width


func _fit() -> void:
	if not is_inside_tree():
		return
	var screen := get_viewport().get_visible_rect().size
	var aspect := screen.x / screen.y
	var height := 2.0 * tan(deg_to_rad(lens) / 2.0) * near
	if aspect >= SHAPE:
		keep_aspect = KEEP_HEIGHT
		set_frustum(height, Vector2.ZERO, near, far)
		return
	var width := height * SHAPE
	keep_aspect = KEEP_WIDTH
	set_frustum(width, Vector2(0.0, (width / aspect - height) / 2.0), near, far)
