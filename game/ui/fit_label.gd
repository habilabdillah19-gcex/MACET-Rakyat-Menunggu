@tool
class_name FitLabel
extends Label
## A label that shrinks its text until it fits the box, so long names never leave a panel.

const SMALLEST := 14

## The size to use when there is room.
@export_range(14, 200) var largest := 30:
	set(value):
		largest = value
		_fit()


func _ready() -> void:
	resized.connect(_fit)
	_fit()


## Use this instead of setting text.
func write(value: String) -> void:
	if value != text:
		text = value
		_fit()


func _fit() -> void:
	if not is_inside_tree() or size.x <= 0.0:
		return
	var font := get_theme_font(&"font")
	var chosen := largest
	while chosen > SMALLEST and not _fits(font, chosen):
		chosen -= 1
	add_theme_font_size_override(&"font_size", chosen)


func _fits(font: Font, font_size: int) -> bool:
	var width := size.x if autowrap_mode != TextServer.AUTOWRAP_OFF else -1.0
	var needed := font.get_multiline_string_size(text, horizontal_alignment, width, font_size)
	return needed.x <= size.x + 0.5 and needed.y <= size.y + 0.5
